<script setup lang="ts">
  import { onMounted, reactive } from 'vue';
  import { useMessage } from 'naive-ui';
  import { getAdbSettings, saveAdbSettings, type AdbSettings } from '@/api/tools/adb';

  const message = useMessage();
  const defaults: AdbSettings = {
    adbPath: 'adb',
    outputFolder: 'D:/AI_Test/Tools/output',
    recordingFolder: 'D:/AI_Test/Tools/output/recordings',
    logFolder: 'D:/AI_Test/Tools/output/logs',
    screenshotFolder: 'D:/AI_Test/Tools/output/screenshots',
    noteFile: 'D:/AI_Test/Tools/documents/备忘模板.md',
    recordingLimit: 180,
    openLogFolder: true,
    confirmFastboot: true,
  };
  const settings = reactive<AdbSettings>({ ...defaults });

  async function load() {
    try {
      const result = await getAdbSettings();
      Object.assign(settings, result.settings);
    } catch (error) {
      message.error(error instanceof Error ? error.message : '读取 ADB 设置失败');
    }
  }

  async function save() {
    try {
      const result = await saveAdbSettings({ ...settings });
      Object.assign(settings, result.settings);
      localStorage.setItem('tools-adb-settings', JSON.stringify(result.settings));
      message.success('ADB 操作设置已保存');
    } catch (error) {
      message.error(error instanceof Error ? error.message : '保存 ADB 设置失败');
    }
  }

  onMounted(load);
</script>

<template>
  <n-grid cols="2 s:2 m:2 l:3 xl:3 2xl:3" responsive="screen">
    <n-grid-item>
      <n-form :label-width="112">
        <n-form-item label="录屏最长时长"><n-input-number v-model:value="settings.recordingLimit" :min="30" :max="600" /><span class="ml-2 text-gray-400">秒</span></n-form-item>
        <n-form-item label="保存日志后操作"><n-switch v-model:value="settings.openLogFolder" /><span class="ml-2 text-gray-400">自动打开日志文件夹并选中日志文件</span></n-form-item>
        <n-form-item label="Fastboot 操作"><n-switch v-model:value="settings.confirmFastboot" /><span class="ml-2 text-gray-400">进入前显示警告确认</span></n-form-item>
        <n-alert type="warning" :show-icon="true">Fastboot 会中断设备连接，执行前请确认目标设备。</n-alert>
        <n-button class="mt-4" type="primary" @click="save">保存操作设置</n-button>
      </n-form>
    </n-grid-item>
  </n-grid>
</template>
