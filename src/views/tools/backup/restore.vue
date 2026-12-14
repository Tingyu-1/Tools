<script setup lang="ts">
  import { computed, h, onMounted, ref } from 'vue';
  import { NInput, useDialog, useMessage } from 'naive-ui';
  import { CloudDownloadOutline, PhonePortraitOutline, RefreshOutline, SaveOutline, CreateOutline, TrashOutline } from '@vicons/ionicons5';
  import { adbAction, getAdbDevices, type AdbDevice, type BackupFile } from '@/api/tools/adb';

  const message = useMessage();
  const dialog = useDialog();
  const devices = ref<AdbDevice[]>([]);
  const serial = ref('');
  const files = ref<BackupFile[]>([]);
  const phoneFiles = ref<{ name: string; path: string }[]>([]);
  const folder = ref('D:/AI_Test/Tools/output/backup');
  const loading = ref(false);
  const saving = ref(false);
  const settingsLoading = ref(false);
  const selectedOnline = computed(() => devices.value.some((device) => device.serial === serial.value && device.state === 'device'));
  const sizeText = (size: number) => size < 1024 ** 2 ? `${(size / 1024).toFixed(1)} KB` : `${(size / 1024 ** 2).toFixed(1)} MB`;

  async function refreshDevices() {
    loading.value = true;
    try {
      const result = await getAdbDevices();
      devices.value = result.devices || [];
      if (!devices.value.some((device) => device.serial === serial.value)) serial.value = devices.value[0]?.serial || '';
      await loadBackups(selectedOnline.value);
    } catch (error) {
      message.error(error instanceof Error ? error.message : '设备刷新失败');
    } finally {
      loading.value = false;
    }
  }

  async function loadBackups(scanPhone = false) {
    try {
      const result = await adbAction('/backups', scanPhone && serial.value ? { serial: serial.value } : {});
      if (!result.ok) throw new Error(result.error || '备份列表读取失败');
      files.value = result.files || [];
      folder.value = result.folder || folder.value;
      phoneFiles.value = typeof result.remote === 'object' ? result.remote.files || [] : [];
    } catch (error) {
      message.error(error instanceof Error ? error.message : '备份列表读取失败');
    }
  }

  async function launchSettings() {
    if (!selectedOnline.value) return;
    settingsLoading.value = true;
    try {
      const result = await adbAction('/settings-launch', { serial: serial.value });
      if (!result.ok) throw new Error(result.error || result.stderr || '设置启动失败');
      message.success('已在手机上启动系统设置');
    } catch (error) { message.error(error instanceof Error ? error.message : '设置启动失败'); }
    finally { settingsLoading.value = false; }
  }

  async function saveLatest() {
    if (!selectedOnline.value) return;
    saving.value = true;
    try {
      const result = await adbAction('/backup/save', { serial: serial.value });
      if (!result.ok) throw new Error(result.error || result.stderr || '备份保存失败');
      message.success(`备份已保存：${result.file}`);
      await loadBackups();
    } catch (error) { message.error(error instanceof Error ? error.message : '备份保存失败'); }
    finally { saving.value = false; }
  }

  function renameFile(file: BackupFile) {
    const input = ref(file.name);
    dialog.create({
      title: '重命名备份',
      content: () => h(NInput, { value: input.value, 'onUpdate:value': (value: string) => input.value = value }),
      positiveText: '保存',
      negativeText: '取消',
      onPositiveClick: async () => {
        try {
          const result = await adbAction('/backup/rename', { oldName: file.name, newName: input.value });
          if (!result.ok) throw new Error(result.error || '重命名失败');
          message.success('备份文件已重命名');
          await loadBackups();
        } catch (error) { message.error(error instanceof Error ? error.message : '重命名失败'); return false; }
      },
    });
  }

  function deleteLocalFile(file: { name: string }) {
    dialog.warning({ title: '确认删除', content: `确定删除本地备份“${file.name}”吗？`, positiveText: '删除', negativeText: '取消', onPositiveClick: async () => {
      try {
        const result = await adbAction('/backup/delete', { name: file.name });
        if (!result.ok) throw new Error(result.error || '删除失败');
        message.success('本地备份已删除');
        await loadBackups();
      } catch (error) { message.error(error instanceof Error ? error.message : '删除失败'); }
    } });
  }

  function deletePhoneFile(file: { name: string }) {
    if (!selectedOnline.value) return;
    dialog.warning({ title: '确认删除', content: `确定删除手机备份“${file.name}”吗？`, positiveText: '删除', negativeText: '取消', onPositiveClick: async () => {
      try {
        const result = await adbAction('/backup/phone-delete', { serial: serial.value, name: file.name });
        if (!result.ok) throw new Error(result.error || result.stderr || '删除失败');
        message.success('手机备份已删除');
        await loadBackups(true);
      } catch (error) { message.error(error instanceof Error ? error.message : '删除失败'); }
    } });
  }

  function importFile(file: BackupFile) {
    if (!selectedOnline.value) return;
    dialog.warning({
      title: '确认导入',
      content: `将 ${file.name} 复制到手机的 MIUI/backup/AllBackup 目录。`,
      positiveText: '导入',
      negativeText: '取消',
      onPositiveClick: async () => {
        try {
          const result = await adbAction('/backup/import', { serial: serial.value, name: file.name });
          if (!result.ok) throw new Error(result.error || result.stderr || '备份导入失败');
          message.success('备份已复制到手机');
        } catch (error) { message.error(error instanceof Error ? error.message : '备份导入失败'); }
      },
    });
  }

  async function savePhoneFile(file: { name: string }) {
    saving.value = true;
    try {
      const result = await adbAction('/backup/save', { serial: serial.value, name: file.name });
      if (!result.ok) throw new Error(result.error || result.stderr || '保存失败');
      message.success('手机备份已保存到电脑');
      await loadBackups();
    } catch (error) { message.error(error instanceof Error ? error.message : '保存失败'); }
    finally { saving.value = false; }
  }

  onMounted(refreshDevices);
</script>

<template>
  <div class="backup-page p-4">
    <div class="page-toolbar mb-4 flex flex-wrap items-center justify-between gap-3">
      <div>
        <div class="text-2xl font-semibold">备份与恢复</div>
        <div class="mt-1 text-gray-400">管理手机 MIUI 备份与电脑端 ZIP 文件</div>
      </div>
      <n-button secondary :loading="loading" @click="refreshDevices"><template #icon><n-icon><RefreshOutline /></n-icon></template>刷新</n-button>
    </div>

    <div class="backup-layout">
      <n-card title="设备" size="small" class="device-panel">
        <n-empty v-if="devices.length === 0" description="暂未发现设备" />
        <div v-else class="device-list">
          <button v-for="device in devices" :key="device.serial" class="device-item" :class="{ active: serial === device.serial }" @click="serial = device.serial; loadBackups(device.state === 'device')">
            <strong>{{ device.model }}</strong>
            <span>{{ device.serial }}</span>
            <small>{{ device.state }}</small>
          </button>
        </div>
      </n-card>

      <div class="operation-panel">
        <n-card title="本地备份" size="small" :bordered="true" class="mb-4">
            <div class="mb-3 text-sm text-gray-500">保存位置：{{ folder }}</div>
            <n-empty v-if="files.length === 0" description="暂无 ZIP 备份" />
            <div v-else class="backup-list">
              <div v-for="file in files" :key="file.name" class="backup-row flex flex-wrap items-center justify-between gap-3">
                <div class="min-w-0"><div class="break-all font-medium">{{ file.name }}</div><div class="mt-1 text-xs text-gray-500">{{ sizeText(file.size) }} · {{ new Date(file.modified).toLocaleString() }}</div></div>
                <div class="flex shrink-0 gap-2">
                  <n-button size="small" secondary @click="renameFile(file)"><template #icon><n-icon><CreateOutline /></n-icon></template>重命名</n-button>
                  <n-button size="small" type="primary" :disabled="!selectedOnline" @click="importFile(file)"><template #icon><n-icon><CloudDownloadOutline /></n-icon></template>导入手机</n-button>
                  <n-button size="small" type="error" secondary @click="deleteLocalFile(file)"><template #icon><n-icon><TrashOutline /></n-icon></template>删除</n-button>
                </div>
              </div>
            </div>
          </n-card>
          <n-card title="手机备份" size="small" :bordered="true">
            <template #header-extra>
              <div class="flex flex-wrap gap-2">
                <n-button secondary :disabled="!selectedOnline" :loading="settingsLoading" @click="launchSettings"><template #icon><n-icon><PhonePortraitOutline /></n-icon></template>启动手机设置</n-button>
                <n-button type="primary" secondary :disabled="!selectedOnline" :loading="saving" @click="saveLatest"><template #icon><n-icon><SaveOutline /></n-icon></template>保存最近备份</n-button>
              </div>
            </template>
            <div class="mb-3 text-sm text-gray-500">手机位置：/sdcard/MIUI/backup/AllBackup</div>
            <n-alert v-if="!selectedOnline" type="warning" :show-icon="true" class="mb-3">选择一台在线设备后显示手机备份。</n-alert>
            <n-empty v-else-if="phoneFiles.length === 0" description="暂无手机 ZIP 备份" />
            <div v-else class="backup-list">
              <div v-for="file in phoneFiles" :key="file.name" class="backup-row flex flex-wrap items-center justify-between gap-3">
                <div class="min-w-0"><div class="break-all font-medium">{{ file.name }}</div><div class="mt-1 text-xs text-gray-500">手机端 ZIP</div></div>
                <div class="flex shrink-0 gap-2">
                  <n-button size="small" type="primary" :loading="saving" @click="savePhoneFile(file)"><template #icon><n-icon><SaveOutline /></n-icon></template>保存电脑</n-button>
                  <n-button size="small" type="error" secondary @click="deletePhoneFile(file)"><template #icon><n-icon><TrashOutline /></n-icon></template>删除</n-button>
                </div>
              </div>
            </div>
          </n-card>
      </div>
    </div>
  </div>
</template>

<style scoped>
  .backup-layout { display: grid; grid-template-columns: 240px minmax(0, 1fr); gap: 16px; align-items: start; }
  .device-panel { min-height: 220px; }
  .device-list { display: grid; gap: 8px; }
  .device-item { width: 100%; padding: 11px 12px; border: 1px solid var(--n-border-color); border-radius: 6px; background: transparent; color: inherit; text-align: left; cursor: pointer; }
  .device-item.active { border-color: var(--n-color-target); background: var(--n-color-hover); }
  .device-item strong, .device-item span, .device-item small { display: block; }
  .device-item span, .device-item small { margin-top: 4px; color: var(--n-text-color-3); font-size: 12px; }
  .backup-row { padding: 14px 0; border-bottom: 1px solid var(--n-border-color); }
  .backup-row:last-child { border-bottom: 0; }
  @media (max-width: 760px) { .backup-layout { grid-template-columns: 1fr; } }
</style>
