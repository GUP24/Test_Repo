Create Procedure stage.sp_JobLogic_AmeriHealth_NewDivReportGroup                                                                                                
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
Purpose : This Proc will run job-specific logic for AmeriHealth New Division-Report Group Report
 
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

	Declare @JL_DataConfigDetailID as varchar(20) = 
		(Select Value from mapJobsRegistry where mapJobsID = @intJobID and KeyValue  = 'JobLogic_DataConfigDetailID')

	Declare @JL_LTD_Policy as varchar(20) = 
		(Select Value from mapJobsRegistry where mapJobsID = @intJobID and KeyValue  = 'JobLogic_LTD_Policy')

	Declare @JL_STD_Policy as varchar(20) =
		(Select Value from mapJobsRegistry where mapJobsID = @intJobID and KeyValue  = 'JobLogic_STD_Policy')

	Declare @JL_TCS_JobID as varchar(10) = 
		(Select Value from mapJobsRegistry where mapJobsID = @intJobID and KeyValue  = 'JobLogic_TCS_JobID')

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
Get - Incomming File Data                        
*******************************************************************/ 
	Set @varLogMsg = 'Get - Incomming File Data' 

	Select Distinct 
		Field7	as ManagerPositionNumber,
		Field11 as FullName, 
		Field12 as Email 
	Into #RollUpFile
	from DataIOGeneric_200 
	Where mapJobID = @intJobID
	AND mapClientID = @intClientID   
	AND mapErrorCode IS NULL
	and mapDirectionFlag = 1 
	Order by Field7

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************                        
 Detail Mapping - Detail                        
*******************************************************************/                        
	Set @varLogMsg = 'Detail Mapping - Detail' 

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
	 Field5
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
	 
		RF.ManagerPositionNumber,		-- KeyField1   
		RF.ManagerPositionNumber,		-- KeyField2  
		RF.ManagerPositionNumber,		-- KeyField3  

		RF.ManagerPositionNumber,
		@JL_STD_Policy AS STD_PolicyNumber,
		@JL_lTD_Policy AS LTD_PolicyNumber,
		Null As Division,	
		Null As Report_Group

	From
	#RollUpFile RF
		left join mapJobDataConfig jdc
			on jdc.mapJobDataConfigDetailID = @JL_DataConfigDetailID
				and jdc.mapjobid = @JL_TCS_JobID -- hardcoded to TCS job (6832)
				and jdc.ActiveConfiguration = 1
				and RF.ManagerPositionNumber = jdc.Field1
		 Where jdc.Field1 is null

	 Select @varLogMsg = @varLogMsg + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'
	 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	Drop Table #RollUpFile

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
