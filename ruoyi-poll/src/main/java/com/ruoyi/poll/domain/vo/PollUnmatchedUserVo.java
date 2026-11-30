package com.ruoyi.poll.domain.vo;

/**
 * 下发预检：本单位匹配不到对象的评议人
 * <p>
 * BEN 身份（非校领导、非中层）只评本单位对象；若其单位名称与本届对象表里的
 * 单位名称不一致（空格、简称、全角半角），下发后该评议人会缺"本单位"票。
 * 下发前用本 VO 把这些人列出来，让管理员先改单位名称。
 *
 * @author ruoyi
 */
public class PollUnmatchedUserVo
{
    /** 工号 */
    private String gh;

    /** 姓名 */
    private String xm;

    /** 单位名称 */
    private String szdw;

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
}
