package com.ruoyi.poll.service;

import java.util.List;

import com.ruoyi.poll.domain.PollTeacherInfo;

/**
 * 数据中心 api 客户端（端口）。
 * <p>
 * 只有“教师信息”一个能力：学校《系统api文档》“数据 api”要求由子系统内部数据同步服务
 * 带权限 token 拉取数据中心数据；本系统只按需同步教师，其余数据不接。
 */
public interface IPollDataCenterClient
{
    /**
     * 拉取教师信息。
     *
     * @return 数据中心返回的教师列表（未清洗，可能含空工号/重复工号）
     */
    List<PollTeacherInfo> fetchTeachers();
}
