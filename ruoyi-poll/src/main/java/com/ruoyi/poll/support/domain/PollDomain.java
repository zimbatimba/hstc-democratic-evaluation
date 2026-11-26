package com.ruoyi.poll.support.domain;

import com.ruoyi.poll.constant.PollEnums.TargetType;

/**
 * 双域域对象（组合接口）
 * <p>
 * 数据库是两套表（poll_bz_* / poll_gb_*），域实现内部封装差异；
 * 上层按职责依赖 {@link TargetStore} / {@link DetailStore} / {@link ResultStore}，
 * 需要全部能力时才依赖本接口。
 */
public interface PollDomain extends TargetStore, DetailStore, ResultStore
{
    /** 域类型 */
    TargetType type();

    /** 文案：班子 / 干部 */
    String label();
}