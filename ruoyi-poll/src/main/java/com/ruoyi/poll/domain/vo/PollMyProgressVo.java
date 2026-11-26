package com.ruoyi.poll.domain.vo;

import java.math.BigDecimal;

/**
 * 评议人的完成率（M6）：班子 / 干部两套
 */
public class PollMyProgressVo
{
    private TaskProgress bz;

    private TaskProgress gb;

    public TaskProgress getBz()
    {
        return bz;
    }

    public void setBz(TaskProgress bz)
    {
        this.bz = bz;
    }

    public TaskProgress getGb()
    {
        return gb;
    }

    public void setGb(TaskProgress gb)
    {
        this.gb = gb;
    }

    /** 单类任务的完成率 */
    public static class TaskProgress
    {
        private Long taskId;

        private int total;

        private int submitted;

        private BigDecimal rate;

        public Long getTaskId()
        {
            return taskId;
        }

        public void setTaskId(Long taskId)
        {
            this.taskId = taskId;
        }

        public int getTotal()
        {
            return total;
        }

        public void setTotal(int total)
        {
            this.total = total;
        }

        public int getSubmitted()
        {
            return submitted;
        }

        public void setSubmitted(int submitted)
        {
            this.submitted = submitted;
        }

        public BigDecimal getRate()
        {
            return rate;
        }

        public void setRate(BigDecimal rate)
        {
            this.rate = rate;
        }
    }
}