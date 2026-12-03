package com.ruoyi.poll.mapper;

import java.util.List;

import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

import com.ruoyi.poll.domain.PollTeacherInfo;

/**
 * 教师信息 Mapper（对应 poll_teacher，数据中心按需同步）
 */
@Mapper
public interface PollTeacherMapper
{
    /** 列表：按工号/姓名/单位模糊过滤 */
    List<PollTeacherInfo> selectTeacherList(PollTeacherInfo query);

    /** 按工号批量 upsert（唯一键 uk_gh，只增改不删） */
    int upsertBatch(@Param("list") List<PollTeacherInfo> list);
}
