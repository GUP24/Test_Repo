Create Procedure stage.sp_JobLogic_AmeriHealthPushV2                                                                                                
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
Purpose : This Proc will run job-specific logic for AmeriHealth 
 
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

	Declare @JL_TCS_JobID as varchar(10) = 
		(Select Value from mapJobsRegistry where mapJobsID = @intJobID and KeyValue  = 'JobLogic_TCS_JobID')

	SELECT @varStoredProc = OBJECT_NAME(@@PROCID)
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
Get ArchiveData
*******************************************************************/ 
Set @varLogMsg = 'Get - ArchiveData Data' 

Select Distinct 
	Keyfield1	as ManagerEMPLID, 
	Keyfield2	as ManagerPositionNumber, 
	Keyfield3	as ReportGroup,
	Field5		as OriginalEmail,
	Field6		as PreviousEmail
into #ArchiveData
From ArchiveDataIOGeneric_200History
Where mapJobID = @intJobID 
	AND mapErrorCode IS NULL
	AND mapArchiveiscurrent = 1

Select @varLogMsg = @varLogMsg + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/****************************************************************** 
Get RollUpFile Data
*******************************************************************/

Set @varLogMsg = 'Get - Incomming File Data' 

	Select Distinct 
		Field6	as ManagerEMPLID,
		Field7	as ManagerPositionNumber,
		Field11 as ManagerFullName, 
		RTrim(LTrim(SUBSTRING(Field11, 1, CHARINDEX(' ', Field11)))) as ManagerFirstName,
		RTrim(LTrim(SUBSTRING(Field11, CHARINDEX(' ', Field11),Len(Field11)))) as ManagerLastName,
		Field12 as ManagerEmail 
	Into #RollUpFile
	from DataIOGeneric_200 
	Where mapJobID = @intJobID
	AND mapClientID = @intClientID   
	AND mapErrorCode IS NULL
	AND mapDirectionFlag = 1 
	AND Field5 = 1
	And isnull(Field12,'') <> ''				/* Required Field */

Select @varLogMsg = @varLogMsg + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/****************************************************************** 
Build Output Data
*******************************************************************/	

Set @varLogMsg = 'Build Output Data' 

Insert Into DataIOGeneric_200 (                        
	 mapJobID,                        
	 mapJobRunLogID,                        
	 mapDirectionFlag,  
	 mapSystemID,                        
	 mapClientID,                        
	 mapRecordType,                        
	 mapActionCode,                        
	 mapErrorCode,                        

	 KeyField1,                        
	 KeyField2,                        
	 KeyField3,

	 Field1,
	 Field2,
	 Field3,
	 Field4,
	 Field5,
 	 Field6,
	 Field7,
	 Field8,
	 Field9,
	 Field10,
	 Field60
	)   

Select 
	@intJobID,						-- mapJobID                      
	@intJobRunLogID,				-- mapJobRunLogID          
	0,								-- mapDirectionFlag                      
	@intSystemID,					-- mapSystemID                      
	@intClientID,					-- mapClientID                                 
	'D',							-- mapRecordType                                   
	Null,							-- mapActionCode                      
	Null,							-- mapErrorCode 
	
	RF.ManagerEMPLID,					/* Keyfield1 */
	RF.ManagerPositionNumber,			/* Keyfield2 */
	isnull(jdc.Field5,jdc.Field4),		/* Keyfield3 */

	Right('00000000' + RF.ManagerEMPLID,8),
	RF.ManagerFirstName,
	RF.ManagerLastName,
	'00',

	isnull(AD.PreviousEmail, isnull(AD.OriginalEmail, RF.ManagerEmail)) as CurrentEmail,  
	rtrim(RF.ManagerEmail) as ManagerEmail, 

	'all users',
	'0001',
	
		case 
		when len(Cast(cast(isnull(jdc.Field5,jdc.Field4) as int) as varchar)) < 3 then 
		right ('000' + Cast(cast(isnull(jdc.Field5,jdc.Field4) as int) as varchar), 3)
		else Cast(cast(isnull(jdc.Field5,jdc.Field4) as int) as varchar) End 
		as ReportGroup, /* ReportGroup or DivisionNumber */

	Null ActionNeeded

	,case when isnull(AD.PreviousEmail,'') <> RF.ManagerEmail then 1 Else 0 End as ReportEmailChange /* Used to track change */

 from #RollUpFile RF

 		join mapJobDataConfig jdc
			on jdc.mapJobDataConfigDetailID = @JL_DataConfigDetailID
				and jdc.mapjobid = @JL_TCS_JobID 
				and jdc.ActiveConfiguration = 1
				and RF.ManagerPositionNumber = jdc.Field1
		 
		 Left Join #ArchiveData AD
			On AD.ManagerEMPLID = RF.ManagerEMPLID							/* Keyfield1 */
			and AD.ManagerPositionNumber = RF.ManagerPositionNumber			/* Keyfield2 */
			and AD.ReportGroup = isnull(jdc.Field5,jdc.Field4)				/* Keyfield3 */

Order by RF.ManagerPositionNumber


Select @varLogMsg = @varLogMsg + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

Drop table #RollUpFile
Drop table #ArchiveData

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

go
dba.stagetodbo
go
