package com.ruoyi.poll.mapper;

import java.util.Date;
import java.util.List;

import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

import com.ruoyi.poll.domain.PollBzDetail;
import com.ruoyi.poll.domain.PollBzItemSnapshot;
import com.ruoyi.poll.domain.PollBzResult;
import com.ruoyi.poll.domain.PollBzScoreSnapshot;
import com.ruoyi.poll.domain.vo.PollEvalItem;
import com.ruoyi.poll.domain.vo.PollParticipationVo;
import com.ruoyi.poll.domain.vo.PollResultItemRow;
import com.ruoyi.poll.domain.vo.PollUnmatchedUserVo;
import com.ruoyi.poll.domain.vo.PollUnsentItem;
import com.ruoyi.poll.domain.vo.ScoreRowVo;

/**
 * 班子域聚合 Mapper（detail / result / 两张 snapshot）
 */
@Mapper
public interface PollBzMapper
{
    int countDetails(@Param("taskId") Long taskId);

    int countSubmitted(@Param("taskId") Long taskId);

    int deleteDetails(@Param("taskId") Long taskId);

    int insertDetails(@Param("list") List<PollBzDetail> list);

    /** 下发矩阵：谁 × 评谁 × 身份 */
    List<PollBzDetail> selectMatrix(@Param("taskId") Long taskId);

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

    int insertScoreSnapshots(@Param("list") List<PollBzScoreSnapshot> list);

    int deleteItemSnapshots(@Param("taskId") Long taskId);

    int insertItemSnapshots(@Param("list") List<PollBzItemSnapshot> list);

    /** 我的待办（只查自己的、未交的、进行中的） */
    List<PollEvalItem> selectPending(@Param("userId") Long userId);

    /** 表单（带归属校验） */
    PollEvalItem selectForm(@Param("detailId") Long detailId, @Param("userId") Long userId);

    /** 抢状态：status 0 -> 1 */
    int markSubmitted(@Param("detailId") Long detailId, @Param("userId") Long userId,
            @Param("submitTime") Date submitTime);

    /** 落匿名结果 */
    int insertResult(PollBzResult result);

    int countMyDetails(@Param("userId") Long userId);

    int countMySubmitted(@Param("userId") Long userId);

    /** 实时结果行：对象 + 票数/三档均分（含零票对象） */
    List<ScoreRowVo> selectScoreRows(@Param("taskId") Long taskId);

    /** 归档结果行：读成绩快照（带对象名称/单位） */
    List<ScoreRowVo> selectScoreSnapshots(@Param("taskId") Long taskId);

    /** 某对象的分项 JSON（实时） */
    List<PollResultItemRow> selectItemRowsByTarget(@Param("taskId") Long taskId, @Param("targetId") Long targetId);

    /** 某任务的全部分项快照（归档） */
    List<PollBzItemSnapshot> selectAllItemSnapshots(@Param("taskId") Long taskId);

    /** 参评率：对象应评 / 已交 */
    List<PollParticipationVo> selectParticipation(@Param("taskId") Long taskId);
}
