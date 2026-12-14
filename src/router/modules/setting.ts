import { RouteRecordRaw } from 'vue-router';
import { Layout } from '@/router/constant';
import { SettingOutlined } from '@vicons/antd';
import { renderIcon } from '@/utils/index';

const routes: Array<RouteRecordRaw> = [
  {
    path: '/setting',
    name: 'Setting',
    redirect: '/setting/adb',
    component: Layout,
    meta: {
      title: '设置页面',
      icon: renderIcon(SettingOutlined),
      sort: 5,
    },
    children: [
      {
        path: 'adb',
        name: 'setting-adb',
        meta: { title: 'ADB 设置' },
        component: () => import('@/views/setting/system/AdbSetting.vue'),
      },
      {
        path: 'video',
        name: 'setting-video',
        meta: { title: '视频设置' },
        component: () => import('@/views/setting/tools/VideoSetting.vue'),
      },
      {
        path: 'backup',
        name: 'setting-backup',
        meta: { title: '备份设置' },
        component: () => import('@/views/setting/tools/BackupSetting.vue'),
      },
    ],
  },
];

export default routes;
