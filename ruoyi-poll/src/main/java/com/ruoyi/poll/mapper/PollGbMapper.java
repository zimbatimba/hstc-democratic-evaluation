package com.ruoyi.poll.mapper;

import java.util.Date;
import java.util.List;

import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

import com.ruoyi.poll.domain.PollGbDetail;
import com.ruoyi.poll.domain.PollGbItemSnapshot;
import com.ruoyi.poll.domain.PollGbResult;
import com.ruoyi.poll.domain.PollGbScoreSnapshot;
import com.ruoyi.poll.domain.vo.PollEvalItem;
import com.ruoyi.poll.domain.vo.PollParticipationVo;
import com.ruoyi.poll.domain.vo.PollResultItemRow;
import com.ruoyi.poll.domain.vo.PollUnmatchedUserVo;
import com.ruoyi.poll.domain.vo.PollUnsentItem;
import com.ruoyi.poll.domain.vo.ScoreRowVo;

/**
 * 干部域聚合 Mapper（detail / result / 两张 snapshot）
 */
@Mapper
public interface PollGbMapper
{
    int countDetails(@Param("taskId") Long taskId);

    int countSubmitted(@Param("taskId") Long taskId);

    int deleteDetails(@Param("taskId") Long taskId);

    int insertDetails(@Param("list") List<PollGbDetail> list);

    /** 下发矩阵：谁 × 评谁 × 身份 */
    List<PollGbDetail> selectMatrix(@Param("taskId") Long taskId);

    /** 未交名单（按人 + 身份聚合） */
    List<PollUnsentItem> selectUnsubmitted(@Param("taskId") Long taskId);

    int countResults(@Param("taskId") Long taskId);

    /** 下发预检：本单位在对象表中匹配不到的评议人（BEN 身份） */
    List<PollUnmatchedUserVo> selectUnmatchedBenUsers(@Param("batchId") Long batchId);

    /** 结果按对象聚合：票数、三档票数/均分、dept_type */
    List<ScoreRowVo> selectScoreAgg(@Param("taskId") Long taskId);

    /** 分项 JSON（归档用） */
    List<PollResultItemRow> selectItemRows(@Param("taskId") Long taskId);

    int deleteScoreSnapshots(@Param("taskId") Long taskId);

    int insertScoreSnapshots(@Param("list") List<PollGbScoreSnapshot> list);

    int deleteItemSnapshots(@Param("taskId") Long taskId);

    int insertItemSnapshots(@Param("list") List<PollGbItemSnapshot> list);

    List<PollEvalItem> selectPending(@Param("userId") Long userId);

    PollEvalItem selectForm(@Param("detailId") Long detailId, @Param("userId") Long userId);

    int markSubmitted(@Param("detailId") Long detailId, @Param("userId") Long userId,
            @Param("submitTime") Date submitTime);

    int insertResult(PollGbResult result);

    int countMyDetails(@Param("userId") Long userId);

    int countMySubmitted(@Param("userId") Long userId);

    List<ScoreRowVo> selectScoreRows(@Param("taskId") Long taskId);

    List<ScoreRowVo> selectScoreSnapshots(@Param("taskId") Long taskId);

    List<PollResultItemRow> selectItemRowsByTarget(@Param("taskId") Long taskId, @Param("targetId") Long targetId);

    List<PollGbItemSnapshot> selectAllItemSnapshots(@Param("taskId") Long taskId);

    List<PollParticipationVo> selectParticipation(@Param("taskId") Long taskId);
}
