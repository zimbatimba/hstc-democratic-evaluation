package com.ruoyi.poll.domain.vo;

/**
 * 某任务的整体进度：应评条数 / 已交条数
 *
 * @author ruoyi
 * @since 2026-10-30
 */
public class PollProgress
{
    /** 应评条数 */
    private Long total;

    /** 已交条数 */
    private Long submitted;

    public Long getTotal()
    {
        return total;
    }

    public void setTotal(Long total)
    {
        this.total = total;
    }

    public Long getSubmitted()
    {
        return submitted;
    }

    public void setSubmitted(Long submitted)
    {
        this.submitted = submitted;
    }
}