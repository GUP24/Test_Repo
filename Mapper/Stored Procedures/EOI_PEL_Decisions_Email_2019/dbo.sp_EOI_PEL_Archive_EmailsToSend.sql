Create Procedure [Stage].[sp_EOI_PEL_Archive_EmailsToSend]	( @intJobID int )
As
BEGIN TRY  
/****************************************
Purpose : Archive Data From ETS_EOI_EmailsToSend To ETS_EOI_EmailsToSend_History    
Returns : None    
Authors : Seamus Cunningham 2019-July-01    
History : 
Notes:   
*****************************************/

Declare @intDaystoArchiveDefault as int = 90
Declare @intDaystoArchive as int = (isnull((Select Value FRom mapJobsRegistry where  Keyvalue = 'VarNumDaysToKeepSendHistory' and MapJobsID = @intJobID),@intDaystoArchiveDefault))
Declare @RemoveArchiveDate as Date = Dateadd(Day, - @intDaystoArchive, GetDate())

DECLARE @intError  int    
DECLARE @varMessage  varchar(255)    
DECLARE @varSPName  varchar(50)    
    
DECLARE @varStoredProc varchar(200)    
DECLARE @varLogMsg  varchar(500)    

SET @varStoredProc  = OBJECT_NAME(@@PROCID)   

/*************************************************************************    
Archive Data From ETS_EOI_EmailsToSend To ETS_EOI_EmailsToSend_History: 
*************************************************************************/
SET  @varLogMsg = 'Archive Data From ETS_EOI_EmailsToSend To ETS_EOI_EmailsToSend_History: '

insert into [ETS_EOI_EmailsToSend_History]
(
	[mapJobID],
	[mapErrorCode],
	[DataLoadDate],
	[RowNumber],
	[EmailTo],
	[FileName],
	[FileCompression],
	[EmailTypeID],
	[EmailBcc],
	[EmailSubject],
	[EmailBody] 
)
Select 
	[mapJobID],
	[mapErrorCode],
	[DataLoadDate],
	[RowNumber],
	[EmailTo],
	[FileName],
	[FileCompression],
	[EmailTypeID],
	[EmailBcc],
	[EmailSubject],
	[EmailBody]
From [ETS_EOI_EmailsToSend] where MapJobID = @intJobID 

SET  @varLogMsg = @varLogMsg + Cast(@@RowCount as varchar)
EXEC sp_dp_LogDataProcessorState @intJobID, -1, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR   

/*************************************************************************    
Remove data from: ETS_EOI_EmailsToSend: 
*************************************************************************/
	SET  @varLogMsg = 'Remove data from: ETS_EOI_EmailsToSend: '

	Delete from [ETS_EOI_EmailsToSend] where MapJobID = @intJobID 

	SET  @varLogMsg = @varLogMsg + Cast(@@RowCount as varchar)
	EXEC sp_dp_LogDataProcessorState @intJobID, -1, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR  
/*************************************************************************    
Remove old data from: ETS_EOI_EmailsToSend_History: 
*************************************************************************/
	SET  @varLogMsg = 'Remove data from: ETS_EOI_EmailsToSend: '

	Delete from [ETS_EOI_EmailsToSend_History] where MapJobID = @intJobID and DataArchiveDate < @RemoveArchiveDate 

	SET  @varLogMsg = @varLogMsg + Cast(@@RowCount as varchar)
	EXEC sp_dp_LogDataProcessorState @intJobID, -1, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR  


END TRY    

/*************************************************************************    
*************************************************************************/  
BEGIN CATCH    
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)   
    
 -- Store the Error Message in the var    
 SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)    
    
 --This will Raise the Error with the SP Name :: Error Message Set Above    
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')    
    
 /*************************************************************************    
 Log Error and Conclude Job Logging to mapDataProcessorMonitor    
 *************************************************************************/    
 EXEC sp_dp_LogDataProcessorState @intJobID, -1, 0, 'Error', @varMessage, 0 ,0    
    
 RAISERROR(@varMessage, 16, 1)    
END CATCH

