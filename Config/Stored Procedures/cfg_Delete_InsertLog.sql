SET QUOTED_IDENTIFIER  OFF    
SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'dbo.cfg_Delete_InsertLogInfo') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure dbo.cfg_Delete_InsertLogInfo
GO
/***********************************************************************************
MODIFICATION HISTORY
    7/12/2002	Yevgeniy Belov

    Populates "CNF_DeleteLog" and "CNF_DeleteLogMessages" tables with error-related info        
    
***********************************************************************************/
CREATE PROCEDURE dbo.cfg_Delete_InsertLogInfo  ( 
    @JobStatus int, 
    @stpName varchar(100),
    @ServerID int,
    @ParamList varchar(1000),
    @CNFMsgID int,
    @CNFSysErrNum int,
    @AuditLogonID int,
    @JobID int OUTPUT    --INPUT/OUTPUT param
)

AS

SET NOCOUNT ON

/* "CNF_DeleteLog" table */
IF ((@JobID <= 0) OR (@JobID IS NULL))
--NEW JOB
    BEGIN
        --get MAX JobID
        SELECT @JobID = ISNULL(MAX(CNFDeleteJobLogID)+1,1) FROM CNF_DeleteLog

        --INSERT JOB
        INSERT INTO dbo.CNF_DeleteLog (CNFDeleteJobLogID, CNFJobStatus, CNFServerID, AuditLogonID) 
        VALUES (@JobID, @JobStatus, @ServerID, @AuditLogonID)
    END
ELSE IF (@JobID > 0)
--UPDATE/ReINSERT JOB 
    BEGIN
        IF EXISTS (SELECT CNFDeleteJobLogID FROM dbo.CNF_DeleteLog WHERE CNFDeleteJobLogID = @JobID)
        --UPDATE JOB (with a new JobStatus value)
            begin
                UPDATE dbo.CNF_DeleteLog 
                SET CNFJobStatus = @JobStatus
                WHERE CNFDeleteJobLogID = @JobID
            end
        ELSE
            begin
                --ReINSERT JOB (after ROLLBACK)
                INSERT INTO dbo.CNF_DeleteLog (CNFDeleteJobLogID, CNFJobStatus, CNFServerID, AuditLogonID) 
                VALUES (@JobID, @JobStatus, @ServerID, @AuditLogonID)
            end
    END


/* "CNF_DeleteLogMessages" table */
--get MAX LogMsgID
DECLARE @LogMsgID int
SELECT @LogMsgID = ISNULL(MAX(CNFMsgSequence)+1,1) FROM CNF_DeleteLogMessages WHERE CNFDeleteJobLogID = @JobID

--INSERT MESSAGE
IF (@CNFMsgID <> 1000) 
    begin
    /* NOT a system error -- ignore passed @CNFSysErrNum  */
        SET @CNFSysErrNum = 0
    end
    
INSERT INTO CNF_DeleteLogMessages (CNFDeleteJobLogID, CNFMsgSequence, CNFMsgID, CNFSPName, CNFParamlist, CNFSysErrNum)
VALUES (@JobID, @LogMsgID, @CNFMsgID, @stpName, @ParamList, @CNFSysErrNum)


RETURN
GO

/* give permissions to "Config" application */
GRANT  EXECUTE  ON [dbo].[cfg_Delete_InsertLogInfo]  TO [configuser]
GO
