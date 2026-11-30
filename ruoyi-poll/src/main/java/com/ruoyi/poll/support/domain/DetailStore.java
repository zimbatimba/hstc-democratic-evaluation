package com.ruoyi.poll.support.domain;

import java.util.Date;
import java.util.List;

import com.ruoyi.poll.domain.vo.PollEvalItem;
import com.ruoyi.poll.domain.vo.PollResultInsertBo;
import com.ruoyi.poll.domain.vo.PollUnmatchedUserVo;
import com.ruoyi.poll.domain.vo.PollUnsentItem;

/**
 * 待办与明细仓储（双域窄接口）
 * <p>
 * 负责下发矩阵、明细计数、我的待办/表单/提交、未交名单。
 */
public interface DetailStore
{
    int countDetails(Long taskId);

    int countSubmitted(Long taskId);

    /** 结果行数（用于对账） */
    int countResults(Long taskId);

    int deleteDetails(Long taskId);

    /** 算矩阵 + 分批写入明细，返回写入条数 */
    int dispatch(Long taskId);

    List<PollEvalItem> selectPending(Long userId);

    PollEvalItem selectForm(Long detailId, Long userId);

    int markSubmitted(Long detailId, Long userId, Date submitTime);

    int insertResult(PollResultInsertBo result);

    int countMyDetails(Long userId);

    int countMySubmitted(Long userId);

    List<PollUnsentItem> selectUnsubmitted(Long taskId);

    /** 下发预检：本单位匹配不到对象的评议人 */
    List<PollUnmatchedUserVo> selectUnmatchedBenUsers(Long batchId);
}