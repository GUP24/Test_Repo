create procedure [dbo].[sp_auto_ASO_Wizard]
(
@mapJobsID int,
@activeEmail bit,
@mapJobEmail varchar(255) OUTPUT,
@periodLength int,
@periodEndOffset int
)
AS

/******************************************************************
Purpose : This Proc will Automatically queue ASO jobs (optimized for ASO Wizard)
Inputs  :   None
Returns :   None
Authors : Felipe De Jesus  07/16/2012
History :
Notes :
*******************************************************************/
DECLARE @intError  int
DECLARE @varMessage  varchar(255)
DECLARE @varSPName  varchar(50)

/*
*/
SET @mapJobEmail = (select EmailAddress
     from mapJobsEmailTo
     where mapJobsID = @mapJobsID)

UPDATE mapJobsRegistry
SET Value = @periodLength
WHERE KeyValue = 'PeriodLength'
AND mapJobsID = @mapJobsID
AND mapEmployersID = 300

UPDATE mapJobsRegistry
SET Value = @periodEndOffset
WHERE KeyValue = 'PeriodEndOffset'
AND mapJobsID = @mapJobsID
AND mapEmployersID = 300


IF @activeEmail = 1
BEGIN
 UPDATE mapJobsEmailTo
 SET Active = @activeEmail
 WHERE mapJobsID = @mapJobsID
 AND EmailAddress = @mapJobEmail
END
ELSE
BEGIN
 UPDATE mapJobsEmailTo
 SET Active = @activeEmail
 WHERE mapJobsID = @mapJobsID
 AND EmailAddress = @mapJobEmail
END


INSERT INTO mapJobsQueue (mapEmployersID, mapJobsID, ScheduledDate, ScheduledTime, mapJobsFrequencyTypeID, Status, ReSchedule, TablesID, AuditLogonID)
VALUES (300, @mapJobsID, CONVERT(VARCHAR(12), GETDATE(), 101), CONVERT(VARCHAR(8),GETDATE(),108), 10, 100, 0, 0, 'ASO Wizard')
/*
*/

IF @@ERROR != 0
 BEGIN
  GOTO ERRORHANDLER
 END

RETURN

ERRORHANDLER:
 --Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



 -- Store the Error Message in the var
 SELECT @varMessage = 'Error There was a problem retrieving the data'

 --This will Raise the Error with the SP Name :: Error Message Set Above
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
 RAISERROR(@varMessage, 16, 1)

 RETURN

go
dba.stagetodbo
go
