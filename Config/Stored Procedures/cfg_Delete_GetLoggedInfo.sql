SET QUOTED_IDENTIFIER  OFF    
SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'dbo.cfg_Delete_GetLoggedInfo') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure dbo.cfg_Delete_GetLoggedInfo
GO
/***********************************************************************************************
MODIFICATION HISTORY
                                 
8/12/2002	Yevgeniy Belov

                gets info from LOG tables.
************************************************************************************************/


CREATE PROCEDURE dbo.cfg_Delete_GetLoggedInfo (
    @JobID int = null,
    @JobStatus int = null
)
WITH ENCRYPTION

AS

IF ((@JobID = 0) OR (@JobID IS NULL))
/* occurs when there is an "Internal SQL error". Pass "internal error" msg (msgID = 1000) back */
    begin
        SELECT 0 AS CNFDeleteJobLogID, 1 AS CNFJobStatus, CNFMessage 
        FROM CNF_CopyMessages_SYS 
        WHERE CNFMessageNumber = 1000 
    end 
ELSE
    begin
        SELECT DL.CNFDeleteJobLogID, DL.CNFJobStatus, MSYS.CNFMessage
        FROM CNF_DeleteLog AS DL     
        INNER JOIN (CNF_DeleteLogMessages AS DLM 
                    INNER JOIN CNF_CopyMessages_SYS AS MSYS ON DLM.CNFMsgID = MSYS.CNFMessageNumber) 
        ON DL.CNFDeleteJobLogID = DLM.CNFDeleteJobLogID 
        WHERE DL.CNFDeleteJobLogID = @JobID AND MSYS.CNFMessageType = @JobStatus
        ORDER BY DLM.CNFMsgSequence
    end



/* this statement return a bunch of extra fields that are not used by ASP */
/*
SELECT DL.CNFDeleteJobLogID, DL.CNFJobStatus, DL.CNFServerID, ltrim(DLM.CNFSPName) AS CNFSPName, 
            ltrim(ISNULL(DLM.CNFParamlist,'')) AS CNFParamlist, MSYS.CNFMessageNumber AS CNFMsgID, DLM.CNFSysErrNum, 
            MSYS.CNFMessageType AS CNFMsgType, DLM.CNFMsgSequence, DL.AuditLogonID, CNFMessage
FROM CNF_DeleteLog AS DL     
INNER JOIN (CNF_DeleteLogMessages AS DLM 
                INNER JOIN CNF_CopyMessages_SYS AS MSYS ON DLM.CNFMsgID = MSYS.CNFMessageNumber) 
ON DL.CNFDeleteJobLogID = DLM.CNFDeleteJobLogID 
WHERE DL.CNFDeleteJobLogID = @JobID AND MSYS.CNFMessageType = @JobStatus
ORDER BY DLM.CNFMsgSequence
*/

/* this statement displays SYSTEM MSG when SQL error occurs */
/*
SELECT DL.CNFDeleteJobLogID, DL.CNFJobStatus, DL.CNFServerID, ltrim(DLM.CNFSPName) AS CNFSPName, 
            ltrim(ISNULL(DLM.CNFParamlist,'')) AS CNFParamlist, MSYS.CNFMessageNumber AS CNFMsgID, DLM.CNFSysErrNum, 
            MSYS.CNFMessageType AS CNFMsgType, DLM.CNFMsgSequence, DL.AuditLogonID, 
            CASE 
                WHEN MSYS.CNFMessageNumber = 1000 THEN SYS.Description
                ELSE MSYS.CNFMessage
            END AS CNFMessage
FROM CNF_DeleteLog AS DL     
INNER JOIN (CNF_DeleteLogMessages AS DLM 
                INNER JOIN CNF_CopyMessages_SYS AS MSYS ON DLM.CNFMsgID = MSYS.CNFMessageNumber
                LEFT OUTER JOIN master.dbo.sysmessages AS SYS ON DLM.CNFSysErrNum = SYS.Error) 
ON DL.CNFDeleteJobLogID = DLM.CNFDeleteJobLogID 
WHERE DL.CNFDeleteJobLogID = @JobID AND MSYS.CNFMessageType = @JobStatus
ORDER BY DLM.CNFMsgSequence
*/

RETURN 
GO

/* give permissions to "Config" application */
GRANT  EXECUTE  ON [dbo].[cfg_Delete_GetLoggedInfo]  TO [configuser]
GO

