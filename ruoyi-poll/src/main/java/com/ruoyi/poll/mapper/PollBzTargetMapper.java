package com.ruoyi.poll.mapper;

import java.util.List;

import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

import com.ruoyi.poll.domain.PollBzTarget;

/**
 * 班子对象 Mapper（v3.1，poll_bz_target）
 */
@Mapper
public interface PollBzTargetMapper
{
    List<PollBzTarget> selectBzTargetList(PollBzTarget query);

    PollBzTarget selectBzTargetById(@Param("batchId") Long batchId, @Param("id") Long id);

    /** 按名称取一条（导入 upsert 用） */
    PollBzTarget selectBzTargetByMc(@Param("batchId") Long batchId, @Param("mc") String mc);

    /** 同届班子名称是否重复（excludeId 用于修改时排除自己） */
    int countByMc(@Param("batchId") Long batchId, @Param("mc") String mc, @Param("excludeId") Long excludeId);

    int insertBzTarget(PollBzTarget target);

    int updateBzTarget(PollBzTarget target);

    int updateStatus(@Param("batchId") Long batchId, @Param("id") Long id, @Param("status") String status);

    int deleteBzTargetsByIds(@Param("batchId") Long batchId, @Param("ids") Long[] ids);

    /** 这批对象在本届是否已有票（有票禁止删除） */
    int countResultsByTargets(@Param("batchId") Long batchId, @Param("ids") Long[] ids);
}
