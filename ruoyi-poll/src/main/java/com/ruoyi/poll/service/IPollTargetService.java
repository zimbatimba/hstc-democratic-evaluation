package com.ruoyi.poll.service;

import java.util.List;

import jakarta.servlet.http.HttpServletResponse;

import org.springframework.web.multipart.MultipartFile;

import com.ruoyi.poll.constant.PollEnums.TargetType;
import com.ruoyi.poll.domain.vo.PollTargetRow;
import com.ruoyi.poll.domain.vo.PollTargetVo;

/**
 * 对象管理（M3，v3.1）
 * <p>
 * 双域差异全部下沉到 PollDomain，本接口只暴露统一结构。
 */
public interface IPollTargetService
{
    List<PollTargetRow> selectTargetList(TargetType type, PollTargetVo query);

    PollTargetRow selectTargetById(TargetType type, Long batchId, Long id);

    int insertTarget(TargetType type, PollTargetVo target);

    int updateTarget(TargetType type, PollTargetVo target);

    int updateStatus(TargetType type, Long batchId, Long id, String status);

    int deleteTargets(TargetType type, Long batchId, Long[] ids);

    String importTargets(TargetType type, Long batchId, MultipartFile file) throws Exception;

    void importTemplate(TargetType type, HttpServletResponse response);

    void exportTargets(TargetType type, HttpServletResponse response, PollTargetVo query);
}