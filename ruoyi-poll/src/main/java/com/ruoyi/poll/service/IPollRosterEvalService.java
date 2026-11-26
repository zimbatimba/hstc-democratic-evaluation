package com.ruoyi.poll.service;

import java.util.List;

import com.ruoyi.poll.constant.PollEnums.TargetType;
import com.ruoyi.poll.domain.vo.PollEvalItem;
import com.ruoyi.poll.domain.vo.PollFormVo;
import com.ruoyi.poll.domain.vo.PollMyProgressVo;
import com.ruoyi.poll.domain.vo.PollSubmitBo;

/**
 * 在线测评（M6，v3.1）：我的待办、表单、提交
 */
public interface IPollRosterEvalService
{
    List<PollEvalItem> selectPending(TargetType type);

    /** 分页版：先解析名册再做 PageHelper，避免分页套到前置查询上 */
    List<PollEvalItem> selectPending(TargetType type, int pageNum, int pageSize);

    PollFormVo selectForm(TargetType type, Long detailId);

    /** 提交：抢 status 0->1 + 落匿名结果，同一事务 */
    void submit(PollSubmitBo bo);

    /** 我的完成率（班子/干部两套） */
    PollMyProgressVo progress();
}
