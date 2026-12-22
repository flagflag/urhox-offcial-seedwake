// 守灯 only. UrhoX Web 1.42.5 omits the normal sampler from the
// deferred terrain pass and carries float height slots into GRASS_ARGS.
(() => {
    if (typeof window === 'undefined' || !window.GPUDevice) return;
    // The 18-layer meadow binds a ~363 MiB compute buffer. WebGPU defaults
    // to 256 MiB per buffer and 128 MiB per storage binding, even on desktop.
    const requestDevice = GPUAdapter.prototype.requestDevice;
    GPUAdapter.prototype.requestDevice = function (descriptor) {
        if (descriptor?.label !== 'UrhoX WebGPU device') return requestDevice.call(this, descriptor);
        const requiredLimits = { ...descriptor.requiredLimits };
        for (const name of ['maxBufferSize', 'maxStorageBufferBindingSize']) {
            const budget = Math.min(this.limits[name], 512 * 1024 * 1024);
            requiredLimits[name] = Math.max(requiredLimits[name] ?? 0, budget);
        }
        return requestDevice.call(this, { ...descriptor, requiredLimits });
    };

    const device = GPUDevice.prototype;
    const makeLayout = device.createBindGroupLayout;
    const makeGroup = device.createBindGroup;
    const terrain = new WeakMap();

    device.createBindGroupLayout = function (descriptor) {
        const entries = descriptor.entries;
        const height = entries.find(e => e.binding === 6 && e.texture?.viewDimension === '2d-array');
        if (!height) return makeLayout.call(this, descriptor);
        const slots = Object.fromEntries(entries.map(e => [e.binding, e]));
        if (slots[2]?.texture?.sampleType === 'uint' && slots[9]?.texture?.sampleType === 'uint' &&
            slots[3]?.texture?.viewDimension === '2d-array' && slots[20]?.sampler && slots[21]?.sampler && !slots[19]) {
            const normal = { binding: 19, visibility: GPUShaderStage.FRAGMENT, sampler: { type: 'filtering' } };
            const layout = makeLayout.call(this, { ...descriptor, entries: [...entries, normal] });
            terrain.set(layout, this.createSampler({ magFilter: 'linear', minFilter: 'linear', mipmapFilter: 'linear' }));
            return layout;
        }
        if (height.visibility === GPUShaderStage.COMPUTE && height.texture.sampleType === 'float' &&
            slots[4]?.buffer?.type === 'read-only-storage' && slots[5]?.buffer?.type === 'storage' &&
            slots[11]?.texture?.viewDimension === '2d-array' && slots[12]?.texture?.sampleType === 'float') {
            const corrected = entries.map(e => e.binding === 6 || e.binding === 12
                ? { ...e, texture: { ...e.texture, sampleType: 'uint' } } : e);
            return makeLayout.call(this, { ...descriptor, entries: corrected });
        }
        return makeLayout.call(this, descriptor);
    };

    device.createBindGroup = function (descriptor) {
        const sampler = terrain.get(descriptor.layout);
        if (!sampler) return makeGroup.call(this, descriptor);
        const entries = [...descriptor.entries, { binding: 19, resource: sampler }];
        return makeGroup.call(this, { ...descriptor, entries });
    };
})();
