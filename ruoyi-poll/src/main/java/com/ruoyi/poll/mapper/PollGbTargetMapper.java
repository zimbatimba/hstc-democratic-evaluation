package com.ruoyi.poll.mapper;

import java.util.List;

import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

import com.ruoyi.poll.domain.PollGbTarget;

/**
 * 干部对象 Mapper（v3.1，poll_gb_target）
 */
@Mapper
public interface PollGbTargetMapper
{
    List<PollGbTarget> selectGbTargetList(PollGbTarget query);

    PollGbTarget selectGbTargetById(@Param("batchId") Long batchId, @Param("id") Long id);

    /** 按工号取一条（导入 upsert 用） */
    PollGbTarget selectGbTargetByGh(@Param("batchId") Long batchId, @Param("gh") String gh);

    /** 同届工号是否重复（excludeId 用于修改时排除自己） */
    int countByGh(@Param("batchId") Long batchId, @Param("gh") String gh, @Param("excludeId") Long excludeId);

    int insertGbTarget(PollGbTarget target);

    int updateGbTarget(PollGbTarget target);

    int updateStatus(@Param("batchId") Long batchId, @Param("id") Long id, @Param("status") String status);

    int deleteGbTargetsByIds(@Param("batchId") Long batchId, @Param("ids") Long[] ids);

    /** 这批对象在本届是否已有票（有票禁止删除） */
    int countResultsByTargets(@Param("batchId") Long batchId, @Param("ids") Long[] ids);
}
