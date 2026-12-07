import QtQuick
import qs.components

Canvas {
  id: chart

  required property var samples
  required property var apuHistory
  required property var gpuHistory
  required property int maxSamples
  required property real critAt
  required property color plotColor
  required property color apuColor
  required property color gpuColor

  onPaint: {
    const ctx = getContext("2d");
    ctx.reset();
    const samples = chart.samples;
    if (!samples || samples.length < 2)
      return;

    const w = width;
    const h = height;
    const apu = chart.apuHistory ?? [];
    const gpu = chart.gpuHistory ?? [];
    const maxW = Math.max(chart.critAt, ...samples, 10);
    const totalC = Qt.color(chart.plotColor);
    const apuC = Qt.color(chart.apuColor);
    const gpuC = Qt.color(chart.gpuColor);

    const xAt = i => (i / (chart.maxSamples - 1)) * w;
    const yAt = v => h - (Math.min(maxW, Math.max(0, v)) / maxW) * h;

    ctx.beginPath();
    ctx.moveTo(xAt(0), h);
    for (let i = 0; i < samples.length; i++)
      ctx.lineTo(xAt(i), yAt(samples[i]));
    ctx.lineTo(xAt(samples.length - 1), h);
    ctx.closePath();
    ctx.fillStyle = Qt.rgba(totalC.r, totalC.g, totalC.b, 0.14);
    ctx.fill();

    ctx.beginPath();
    ctx.moveTo(xAt(0), yAt(samples[0]));
    for (let i = 1; i < samples.length; i++)
      ctx.lineTo(xAt(i), yAt(samples[i]));
    ctx.strokeStyle = Qt.rgba(totalC.r, totalC.g, totalC.b, 0.9);
    ctx.lineWidth = 1.5;
    ctx.lineJoin = "round";
    ctx.lineCap = "round";
    ctx.stroke();

    const nApu = Math.min(samples.length, apu.length);
    const hasApu = nApu >= 2 && apu.some(v => v > 0);
    if (hasApu) {
      const apuAt = i => Math.min(samples[i], Math.max(0, apu[i]));

      ctx.beginPath();
      ctx.moveTo(xAt(0), h);
      for (let i = 0; i < nApu; i++)
        ctx.lineTo(xAt(i), yAt(apuAt(i)));
      ctx.lineTo(xAt(nApu - 1), h);
      ctx.closePath();
      ctx.fillStyle = Qt.rgba(apuC.r, apuC.g, apuC.b, 0.30);
      ctx.fill();

      ctx.beginPath();
      ctx.moveTo(xAt(0), yAt(apuAt(0)));
      for (let i = 1; i < nApu; i++)
        ctx.lineTo(xAt(i), yAt(apuAt(i)));
      ctx.strokeStyle = Qt.rgba(apuC.r, apuC.g, apuC.b, 0.9);
      ctx.lineWidth = 1.25;
      ctx.lineJoin = "round";
      ctx.lineCap = "round";
      ctx.stroke();
    }

    const nGpu = Math.min(samples.length, gpu.length);
    const hasGpu = nGpu >= 2 && gpu.some(v => v > 0);
    if (hasGpu) {
      const baseAt = i => i < apu.length ? Math.min(samples[i], Math.max(0, apu[i])) : 0;
      const topAt = i => Math.min(samples[i], baseAt(i) + Math.max(0, gpu[i]));

      ctx.beginPath();
      ctx.moveTo(xAt(0), yAt(baseAt(0)));
      for (let i = 0; i < nGpu; i++)
        ctx.lineTo(xAt(i), yAt(topAt(i)));
      for (let i = nGpu - 1; i >= 0; i--)
        ctx.lineTo(xAt(i), yAt(baseAt(i)));
      ctx.closePath();
      ctx.fillStyle = Qt.rgba(gpuC.r, gpuC.g, gpuC.b, 0.36);
      ctx.fill();

      ctx.beginPath();
      ctx.moveTo(xAt(0), yAt(topAt(0)));
      for (let i = 1; i < nGpu; i++)
        ctx.lineTo(xAt(i), yAt(topAt(i)));
      ctx.strokeStyle = Qt.rgba(gpuC.r, gpuC.g, gpuC.b, 0.9);
      ctx.lineWidth = 1.25;
      ctx.lineJoin = "round";
      ctx.lineCap = "round";
      ctx.stroke();
    }
  }
}
