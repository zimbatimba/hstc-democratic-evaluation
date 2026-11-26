package com.ruoyi.poll.mapper;

import java.util.List;

import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

import com.ruoyi.poll.domain.vo.PollArchiveTargetRow;
import com.ruoyi.poll.domain.vo.PollArchiveUserRow;

/**
 * 档案查询 Mapper（M8，只读）
 */
@Mapper
public interface PollArchiveMapper
{
    /** 按工号查历届参评：届 × 任务类型 × 身份 */
    List<PollArchiveUserRow> selectUserHistory(@Param("gh") String gh);

    /** 干部对象历届成绩（gh 跨届） */
    List<PollArchiveTargetRow> selectGbTargetHistory(@Param("gh") String gh);

    /** 班子对象当前届成绩（无跨届身份） */
    List<PollArchiveTargetRow> selectBzTargetHistory(@Param("targetId") Long targetId,
            @Param("batchId") Long batchId);
}
