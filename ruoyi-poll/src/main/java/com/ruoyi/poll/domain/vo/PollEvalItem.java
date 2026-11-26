package com.ruoyi.poll.domain.vo;

/**
 * 待办测评列表行（明细 + 对象）
 * <p>
 * 前端「中层领导班子测评 / 中层干部测评」两个列表页直接渲染它：
 * 测评对象=mc、所在单位=szdw、现任职务=zw、评议人类型=identityType（身份快照，不是当前身份）。
 *
 * @author ruoyi
 */
public class PollEvalItem
{
    /** 明细行主键（提交时用它定位那一条） */
    private Long detailId;

    /** 任务ID */
    private Long taskId;

    /** 对象ID（v3.1 代理键） */
    private Long targetId;

    /** 对象类型: 1-班子, 2-干部 */
    private Long targetType;

    /** 评价主体快照: BEN/MID/LEADER */
    private String identityType;

    /** 测评对象名称/姓名 */
    private String mc;

    /** 所在单位 */
    private String szdw;

    /** 现任职务（班子为空） */
    private String zw;

    /** 排序号 */
    private Long sort;

    public Long getDetailId()
    {
        return detailId;
    }

    public void setDetailId(Long detailId)
    {
        this.detailId = detailId;
    }

    public Long getTaskId()
    {
        return taskId;
    }

    public void setTaskId(Long taskId)
    {
        this.taskId = taskId;
    }

    public Long getTargetId()
    {
        return targetId;
    }

    public void setTargetId(Long targetId)
    {
        this.targetId = targetId;
    }

    public Long getTargetType()
    {
        return targetType;
    }

    public void setTargetType(Long targetType)
    {
        this.targetType = targetType;
    }

    public String getIdentityType()
    {
        return identityType;
    }

    public void setIdentityType(String identityType)
    {
        this.identityType = identityType;
    }

    public String getMc()
    {
        return mc;
    }

    public void setMc(String mc)
    {
        this.mc = mc;
    }

    public String getSzdw()
    {
        return szdw;
    }

    public void setSzdw(String szdw)
    {
        this.szdw = szdw;
    }

    public String getZw()
    {
        return zw;
    }

    public void setZw(String zw)
    {
        this.zw = zw;
    }

    public Long getSort()
    {
        return sort;
    }

    public void setSort(Long sort)
    {
        this.sort = sort;
    }
}