package com.ruoyi.poll.domain;

import org.apache.commons.lang3.builder.ToStringBuilder;
import org.apache.commons.lang3.builder.ToStringStyle;
import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 评议人名册 poll_user（v3.1）
 * <p>
 * 一行 = 某一届名册里的一个人；id 是代理键，gh 是工号（同届唯一、跨届可重复）。
 * 完成情况不落库，由 poll_*_detail 实时聚合。
 *
 * @author ruoyi
 */
public class PollUser extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    /** 主键（bigint 代理键） */
    private Long id;

    /** 所属届 */
    private Long batchId;

    /** 工号（= sys_user.user_name） */
    @Excel(name = "工号")
    private String gh;

    /** 姓名 */
    @Excel(name = "姓名")
    private String xm;

    /** 所在单位名称（派发靠它匹配） */
    @Excel(name = "所在单位")
    private String szdw;

    /** 当前身份: BEN-本单位教职工, MID-中层干部, LEADER-校领导 */
    @Excel(name = "身份", readConverterExp = "BEN=本单位教职工,MID=中层干部,LEADER=校领导")
    private String currentIdentity;

    /** 状态: 0-正常, 1-停用 */
    @Excel(name = "状态", readConverterExp = "0=正常,1=停用")
    private String status;

    public Long getId()
    {
        return id;
    }

    public void setId(Long id)
    {
        this.id = id;
    }

    public Long getBatchId()
    {
        return batchId;
    }

    public void setBatchId(Long batchId)
    {
        this.batchId = batchId;
    }

    public String getGh()
    {
        return gh;
    }

    public void setGh(String gh)
    {
        this.gh = gh;
    }

    public String getXm()
    {
        return xm;
    }

    public void setXm(String xm)
    {
        this.xm = xm;
    }

    public String getSzdw()
    {
        return szdw;
    }

    public void setSzdw(String szdw)
    {
        this.szdw = szdw;
    }

    public String getCurrentIdentity()
    {
        return currentIdentity;
    }

    public void setCurrentIdentity(String currentIdentity)
    {
        this.currentIdentity = currentIdentity;
    }

    public String getStatus()
    {
        return status;
    }

    public void setStatus(String status)
    {
        this.status = status;
    }

    @Override
    public String toString()
    {
        return new ToStringBuilder(this, ToStringStyle.MULTI_LINE_STYLE)
            .append("id", getId())
            .append("batchId", getBatchId())
            .append("gh", getGh())
            .append("xm", getXm())
            .append("szdw", getSzdw())
            .append("currentIdentity", getCurrentIdentity())
            .append("status", getStatus())
            .append("createTime", getCreateTime())
            .toString();
    }
}
