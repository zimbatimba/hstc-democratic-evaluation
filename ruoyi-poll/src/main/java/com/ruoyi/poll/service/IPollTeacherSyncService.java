package com.ruoyi.poll.service;

import java.util.List;

import com.ruoyi.poll.domain.PollTeacherInfo;

/**
 * 教师信息同步（数据中心 api 按需同步）。
 * <p>
 * 学校要求“教师信息每学期一次”，本系统只在管理员点击时拉取一次，不建定时任务。
 */
public interface IPollTeacherSyncService
{
    /** 同步开关是否打开（关闭时前端禁用“同步教师信息”按钮） */
    boolean isEnabled();

    /**
     * 从数据中心拉取教师信息并写入本地（按工号 upsert，只增改不删）。
     *
     * @return 实际写入的教师条数
     */
    int syncTeachers();

    /** 本地教师信息列表 */
    List<PollTeacherInfo> selectTeacherList(PollTeacherInfo query);
}
