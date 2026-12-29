const assert = require('node:assert/strict');
const { loadJs } = require('./lib/load-js.cjs');

const SoundLogic = loadJs('shell/lib/SoundLogic.js');

// Device vs playback stream classification
assert.equal(SoundLogic.isAudioDevice({ isStream: false, isSink: true, audio: {} }), true);
assert.equal(SoundLogic.isAudioDevice({ isStream: false, isSink: false, audio: {} }), true);
assert.equal(SoundLogic.isAudioDevice({ isStream: true, isSink: true, audio: {} }), false);
assert.equal(SoundLogic.isAudioDevice({ isStream: false, isSink: true, audio: null }), false);

assert.equal(SoundLogic.isPlaybackStream({ isStream: true, isSink: true, audio: {} }), true);
assert.equal(SoundLogic.isPlaybackStream({ isStream: true, isSink: false, audio: {} }), false);
assert.equal(SoundLogic.isPlaybackStream({ isStream: false, isSink: true, audio: {} }), false);
assert.equal(SoundLogic.isPlaybackStream({ isStream: true, isSink: true, audio: null }), false);

// Device labels prefer description -> nickname -> name and strip control whitespace
assert.equal(SoundLogic.deviceLabel({ description: 'Built-in\tAudio\nStereo', nickname: 'Nick', name: 'alsa' }), 'Built-in Audio Stereo');
assert.equal(SoundLogic.deviceLabel({ description: '', nickname: 'Headphones', name: 'alsa' }), 'Headphones');
assert.equal(SoundLogic.deviceLabel({ description: '', nickname: '', name: 'speaker-a' }), 'speaker-a');
assert.equal(SoundLogic.deviceLabel(null), '');

// Stream titles prefer application.name, replacing WEBRTC VoiceEngine with binary name
const tr = text => 'TR:' + text;
assert.equal(
    SoundLogic.streamTitle({ properties: { 'application.name': 'Firefox', 'application.process.binary': 'firefox' } }, tr),
    'Firefox',
    'Never translate application names'
);
assert.equal(
    SoundLogic.streamTitle({ properties: { 'application.name': 'WEBRTC VoiceEngine', 'application.process.binary': 'vesktop' } }, tr),
    'vesktop'
);
assert.equal(
    SoundLogic.streamTitle({ properties: { 'application.name': 'WEBRTC VoiceEngine' } }, tr),
    'WEBRTC VoiceEngine'
);
assert.equal(
    SoundLogic.streamTitle({ properties: {}, nickname: '', description: '', name: '' }, tr),
    'TR:Unknown application'
);

// Stream subtitles filter out generic placeholders and duplicates of the title
assert.equal(SoundLogic.streamSubtitle({ properties: { 'media.name': 'AudioStream' } }, 'Firefox'), '');
assert.equal(SoundLogic.streamSubtitle({ properties: { 'media.name': 'Playback' } }, 'Spotify'), '');
assert.equal(SoundLogic.streamSubtitle({ properties: { 'media.name': 'ALSA Playback' } }, 'Game'), '');
assert.equal(SoundLogic.streamSubtitle({ properties: { 'media.name': '/dev/zero' } }, 'pw-play'), '');
assert.equal(SoundLogic.streamSubtitle({ properties: { 'media.name': 'Spotify' } }, 'Spotify'), '');
assert.equal(SoundLogic.streamSubtitle({ properties: { 'media.name': 'Cool Song' } }, 'Music Player'), 'Cool Song');

// Icon candidates are deduplicated and omit WEBRTC VoiceEngine
assert.deepEqual(
    Array.from(SoundLogic.iconCandidates({
        properties: {
            'application.icon-name': 'firefox',
            'application.id': 'firefox',
            'application.process.binary': 'firefox',
            'application.name': 'Firefox'
        }
    })),
    ['firefox', 'Firefox']
);
assert.deepEqual(
    Array.from(SoundLogic.iconCandidates({
        properties: {
            'application.name': 'WEBRTC VoiceEngine',
            'application.process.binary': 'discord'
        }
    })),
    ['discord']
);

// Stable stream ordering by PipeWire node id
const sorted = Array.from(SoundLogic.sortStreams([{ id: 42 }, { id: 7 }, { id: 19 }]));
assert.deepEqual(sorted.map(node => node.id), [7, 19, 42]);

console.log('PASS SoundLogic unit tests: classification, labeling, subtitles, icon candidates, and sorting');
