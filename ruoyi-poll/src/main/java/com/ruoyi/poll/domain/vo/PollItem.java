package com.ruoyi.poll.domain.vo;

/**
 * 一个评价项：code 存库（item1..itemN），name 是页面上的中文标题。
 *
 * @author ruoyi
 */
public class PollItem
{
    /** 项编码，如 item1 */
    private String code;

    /** 项名称，如「坚持党的全面领导，坚决落实“两个维护”」 */
    private String name;

    public PollItem()
    {
    }

    public PollItem(String code, String name)
    {
        this.code = code;
        this.name = name;
    }

    public String getCode()
    {
        return code;
    }

    public void setCode(String code)
    {
        this.code = code;
    }

    public String getName()
    {
        return name;
    }

    public void setName(String name)
    {
        this.name = name;
    }
}