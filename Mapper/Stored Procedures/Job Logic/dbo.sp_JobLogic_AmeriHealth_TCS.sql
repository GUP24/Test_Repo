Create Procedure stage.Sp_JobLogic_AmeriHealth_TCS
      (
       @intClientID  as int,
       @intJobID  as int,
       @intSystemID  as int,
       @intJobRunLogID  as int,
       @intTestMode  as int,
       @intAuditMode  as int,
       @intTrackChanges as int
      )


As
Begin
Begin Try 
/****************************************************************** 
Purpose : This Proc will run job-specific logic for AmeriHealth TCS
 
Inputs : ClientID 
  JobID 
  TestMode 
  AuditMode 
  TrackChanges 
 
Returns : None 
 
Authors : Séamus Cunningham 2019-08-16 
 
History : 
 
Notes : New Feed TASK0348118 
 
*******************************************************************/

	Declare @intError    int 
	Declare @varMessage    varchar(255) 
	Declare @varSPName    varchar(50) 
 
	Declare @varStoredProc   varchar(200) 
	Declare @varLogMsg    varchar(500) 

	Declare @vcRegValue    varchar(255) 
	Declare @dteRunDate    DateTime 

/****************************************************************** 
Get Registry Keys
*******************************************************************/ 
	Declare @JL_DataConfigDetailID as varchar(20) = 
		(Select Value from mapJobsRegistry where mapJobsID = @intJobID and KeyValue  = 'JobLogic_DataConfigDetailID')

	Set @varStoredProc = object_name(@@procid)

/****************************************************************** 
  Set Run Date 
*******************************************************************/ 
	Set @varLogMsg = 'Set Run Date' 
 
	Exec sp_mapGetDBRegValue @intClientID, 
		  @intJobID, 
		  'JobRunDate', 
		  @vcRegValue OUTPUT 
 
	If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0) 
	Begin 
	 Set @dteRunDate = convert(datetime,convert(varchar(8),getdate(),112))
	End 
	Else 
	Begin 
	 Set @dteRunDate = Convert (DateTime, @vcRegValue) 
	End 
 
	SET @vcRegValue = NULL 

	SET @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(8), @dteRunDate, 112) 
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/****************************************************************** 
Get RollUpFile Data
*******************************************************************/ 
Set @varLogMsg = 'Get - Incomming File Data' 

Select Distinct
	Field1 as EMPLID,
	Field7 as ManagerPositionNumber
into #TmpRollupFile
from DataIOGeneric_200
Where mapJobID = @intJobID
	AND mapClientID = @intClientID   
	AND mapErrorCode IS NULL
	AND mapDirectionFlag = 1 
	AND Field5 = '1'

Select @varLogMsg = @varLogMsg + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/****************************************************************** 
Update TCSCoverage Division 
*******************************************************************/ 
Set @varLogMsg = 'Update - TCSCoverage Division' 

Update DC
	set  DC.Division = jdc.Field4  /* Mapped Division */
From [dbo].[DataIOTCSCoverage] DC
	
	Join #TmpRollupFile RF
	On RF.EMPLID = DC.EmployeeID

	join mapJobDataConfig jdc
	on jdc.mapJobDataConfigDetailID = @JL_DataConfigDetailID
		and jdc.mapjobid = @intJobID 
		and jdc.ActiveConfiguration = 1
		and RF.ManagerPositionNumber = jdc.Field1
		and ( DC.Policy = jdc.Field2 or DC.Policy = jdc.Field3)  
Where 
	DC.MapJobID = @intJobID
	AND DC.mapClientID = @intClientID
	and DC.mapDirectionFlag = 0

Select @varLogMsg = @varLogMsg + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/****************************************************************** 
Update FMLA ReportingGroup 
*******************************************************************/ 
Set @varLogMsg = 'Update - FMLA ReportingGroup ' 

Update DF
	set  ReportingGroup = jdc.Field5  /*Mapped Reporting Group*/
From [dbo].[DataIOTCSFMLA2] DF

	Join #TmpRollupFile RF
	On RF.EMPLID = DF.EmployeeID

	Join mapJobDataConfig jdc
	on jdc.mapJobDataConfigDetailID = @JL_DataConfigDetailID
		and jdc.mapjobid = @intJobID 
		and jdc.ActiveConfiguration = 1
		and RF.ManagerPositionNumber = jdc.Field1
		
Where DF.MapJobID = @intJobID and DF.mapDirectionFlag = 0

Select @varLogMsg = @varLogMsg + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

Drop table #TmpRollupFile

END Try 
/********************************************************************************************** 
**********************************************************************************************/ 

Begin Catch 
 
  --Get the SP Name 
SELECT @varSPName = OBJECT_NAME(@@PROCID)
 
 -- Store the Error Message in the var 
 Select @varMessage = 
  Case @intError 
   When 1 Then 'Error: There was a problem with ' + @varLogMsg + '.' 
   Else 'General Error at ' + Cast(@intError as varchar) 
  End 
 
 --This will Raise the Error with the SP Name :: Error Message Set Above 
 Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'') 
 
 /************************************************************************* 
  Log Error and Conclude Job Logging to mapDataProcessorMonitor 
 *************************************************************************/ 
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0 
 
 RaisError(@varMessage, 16, 1) 
 
End Catch 
End
GO
DBA.stagetoDBO 
GO
