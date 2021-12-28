Create Procedure stage.sp_JobLogic_AmeriHealth_UpdateDataConfigTable_Master                                                                                                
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
Purpose : This Proc will run job-specific logic for AmeriHealth To Update the DataConfig Table of the TCS Job
 
MASTER SP is used to update the Mapper Config Database from RT or PROD, Only! 

Inputs : ClientID 
  JobID 
  TestMode 
  AuditMode 
  TrackChanges 
 
Returns : None 
 
Authors : Séamus Cunningham 2019-08-30 
 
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
	
	Declare @varErrorMsg   varchar(500) = Null

	Declare @FlagDEVEnviormant as bit = 0 
	if (Select DatabaseName from mapServerAddresses where mapServerAddressesID = 1) not in ( 'Mapper_RT','MapperP') 
		Set @FlagDEVEnviormant = 1

	Declare @FlagInvalidHeading as bit = 0  
	Declare @FlagInvalidRows as bit =  0
	Declare @FlagDuplicateDataInConfigTable as bit =  0
	Declare @FlagDuplicateDataInFile as bit =  0
	Declare @FlagInvalidConfigIDs as bit =  0

/****************************************************************** 
NON MapperD Enviormant
*******************************************************************/ 
If @FlagDEVEnviormant = 1
Begin 
	
		Set @varErrorMsg = 'The Mapper Config Database, can only be updated from RT or PROD. Update FAILED!'

		SET @varLogMsg = @varErrorMsg
		EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

		RaisError(@varErrorMsg, 16, 1) 
End 

/****************************************************************** 
Get Registry Keys
*******************************************************************/ 
	Declare @JL_DataConfigDetailID as varchar(20) = 
		(Select Value from mapJobsRegistry where mapJobsID = @intJobID and KeyValue  = 'JobLogic_DataConfigDetailID')

	Declare @MapFileFormatID as Int = 
		(Select Value from mapJobsRegistry where mapJobsID = @intJobID and KeyValue  = 'JobLogic_FileFormatID_LoadFile')

	Declare @JL_TCS_JobID as Int = 
		(Select Value from mapJobsRegistry where mapJobsID = @intJobID and KeyValue  = 'JobLogic_TCS_JobID')

	Declare @DefaultActiveConfigSetting as int = 
		isnull((Select Value from mapJobsRegistry where mapJobsID = @intJobID and KeyValue  = 'JobLogic_Default_ActiveConfigSetting'),0)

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
Validate Header Row
*******************************************************************/ 
	Set @varLogMsg = 'Validate Header Row' 

	Declare @HeaderName1 as Varchar(255)
	Declare @HeaderName2 as Varchar(255)
	Declare @HeaderName3 as Varchar(255)
	Declare @HeaderName4 as Varchar(255)
	Declare @HeaderName5 as Varchar(255)

	Select @HeaderName1 = HeaderName from mapFieldFormats where MapFileFormatsID = @MapFileFormatID and FieldName = 'Field1' 
	Select @HeaderName2 = HeaderName from mapFieldFormats where MapFileFormatsID = @MapFileFormatID and FieldName = 'Field2'
	Select @HeaderName3 = HeaderName from mapFieldFormats where MapFileFormatsID = @MapFileFormatID and FieldName = 'Field3'
	Select @HeaderName4 = HeaderName from mapFieldFormats where MapFileFormatsID = @MapFileFormatID and FieldName = 'Field4'
	Select @HeaderName5 = HeaderName from mapFieldFormats where MapFileFormatsID = @MapFileFormatID and FieldName = 'Field5'

	Select Field1, Field2, Field3, Field4, Field5
	into #TmpHeaderRow
	from DataIOGeneric_200
	Where mapJobID = @intJobID
		AND mapClientID = 50001219
		AND mapErrorCode IS NULL
		AND mapDirectionFlag = 1
		And Field1 Like @HeaderName1
		And Field2 Like @HeaderName2
		And Field3 Like @HeaderName3
		And Field4 Like @HeaderName4
	And Field5 Like @HeaderName5

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

/****************************************************************** 
Validate Data Format
*******************************************************************/ 
	Set @varLogMsg = 'Validate Data Format' 

	Select Distinct
		Field1 as ManagerPositionNumber,
		Field2 as STD_Policy,
		Field3 as LTD_Policy,
		Field4 as Division,
		Field5 as ReportGroup,
	
		Field6 as DataConfigID,

		case when Len(isnull(Field1,'')) = 8 then 1 else 0 End +
		case when Len(isnull(Field2,'')) = 8 then 1 else 0 End +
		case when Len(isnull(Field3,'')) = 8 then 1 else 0 End +
		case when Len(isnull(Field4,'')) = 4 then 1 else 0 End +
		case when Len(isnull(Field5,'')) = 6 then 1 else 0 End +
		case when isnumeric(isnull(Field1,'x')) = 1 then 1 else 0 End +
		case when isnumeric(isnull(Field2,'x')) = 1 then 1 else 0 End +
		case when isnumeric(isnull(Field3,'x')) = 1 then 1 else 0 End +
		case when isnumeric(isnull(Field4,'x')) = 1 then 1 else 0 End + 
		case when isnumeric(isnull(Field5,'x')) = 1 then 1 else 0 End as CorrectFormat,

		case when Len(isnull(Field6,'')) >= 1 then 1 else 0 End +
		case when isnumeric(isnull(Field6,'x')) = 1 then 1 else 0 End as ValidConfigID

	into #TmpUpdateFile
	from DataIOGeneric_200
	Where mapJobID = @intJobID
		AND mapClientID = 50001219
		AND mapErrorCode IS NULL
		AND mapDirectionFlag = 1
		And Field1 <> @HeaderName1

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

/****************************************************************** 
Validate Data is not alraedy loaded
*******************************************************************/ 
	Set @varLogMsg = 'Validate Data is not alraedy loaded' 

	/* Unique ManagerPositionNumber(s) */
	Select 
		jdc.Field1 as 'ManagerPositionNumber',
		jdc.Field2 as STD_Policy,
		jdc.Field3 as LTD_Policy,
		jdc.Field4 as Division,
		jdc.Field5 as ReportGroup

	into #CurrentDataConfig1

	From Mapper_Config..mapJobDataConfig jdc

	Join #TmpUpdateFile UF 
		On UF.ManagerPositionNumber = jdc.Field1

	Where 
		jdc.mapJobID = @JL_TCS_JobID
		and jdc.mapJobDataConfigDetailID = @JL_DataConfigDetailID

	/* Unique Division(s) */
	Select 
		jdc.Field1 as 'ManagerPositionNumber',
		jdc.Field2 as STD_Policy,
		jdc.Field3 as LTD_Policy,
		jdc.Field4 as Division,
		jdc.Field5 as ReportGroup

	into #CurrentDataConfig2

	From Mapper_Config..mapJobDataConfig jdc

	Join #TmpUpdateFile UF 
		On UF.Division = jdc.Field4

	Where 
		jdc.mapJobID = @JL_TCS_JobID
		and jdc.mapJobDataConfigDetailID = @JL_DataConfigDetailID
	
	/* Unique ReportGroup(s) */
	Select 
		jdc.Field1 as 'ManagerPositionNumber',
		jdc.Field2 as STD_Policy,
		jdc.Field3 as LTD_Policy,
		jdc.Field4 as Division,
		jdc.Field5 as ReportGroup

	into #CurrentDataConfig3

	From Mapper_Config..mapJobDataConfig jdc

	Join #TmpUpdateFile UF 
		On UF.ReportGroup = jdc.Field5

	Where 
		jdc.mapJobID = @JL_TCS_JobID
		and jdc.mapJobDataConfigDetailID = @JL_DataConfigDetailID

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

/****************************************************************** 
Set Validation Flags 
*******************************************************************/ 
	Set @varLogMsg = 'Set Validation Flags'

	If (Select Count(*) from #TmpHeaderRow) <> 1 
		Set @FlagInvalidHeading = 1
	
	If (Select Count(*) from #TmpUpdateFile where CorrectFormat <> 10) > 0 	  
		Set @FlagInvalidRows = 1

	If (Select Count(*) from #CurrentDataConfig1) > 0 
		Set @FlagDuplicateDataInConfigTable = 1
 
 	If (Select Count(*) from #CurrentDataConfig2) > 0 
		Set @FlagDuplicateDataInConfigTable = 1

	If (Select Count(*) from #CurrentDataConfig3) > 0 
		Set @FlagDuplicateDataInConfigTable = 1
 
	If exists(Select ManagerPositionNumber, Count(*) from  #TmpUpdateFile Group by ManagerPositionNumber Having Count(*) > 1) 	  
		Set @FlagDuplicateDataInFile = 1

	If (Select Count(*) from #TmpUpdateFile where ValidConfigID <> 2) > 0  
		Set @FlagInvalidConfigIDs = 1

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
/****************************************************************** 
MapperD Enviormant
*******************************************************************/ 
if @FlagDEVEnviormant <> 1 
Begin
	/****************************************************************** 
	If all Valid, Load Data to config Table 
	*******************************************************************/ 
	Set @varLogMsg = 'Load Data to config Table'

	If (@FlagInvalidHeading = 0) and (@FlagInvalidRows = 0) and (@FlagDuplicateDataInConfigTable = 0) and (@FlagDuplicateDataInFile = 0) 
	Begin 
			insert into Mapper_Config..mapJobDataConfig (
			mapJobDataConfigDetailID,
			mapClientID,
			mapJobID,
			ActiveConfiguration,
			field1,
			field2,
			field3,
			field4,
			field5
			) 
			Select 
			@JL_DataConfigDetailID			as mapJobDataConfigDetailID,
			50001219						as mapClientID,
			@JL_TCS_JobID					as mapJobID,
			@DefaultActiveConfigSetting		as ActiveConfiguration,
			ManagerPositionNumber,
			STD_Policy,
			LTD_Policy,
			Division,
			ReportGroup
			from #TmpUpdateFile

			SET @varLogMsg = @varLogMsg + ' - ' + convert(varchar(6),@@rowcount) + ' rows updated.'
			EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

			/****************************************************************** 
			Get Output Data for non-DEV Envoirments & Email Report
			*******************************************************************/ 
			Set @varLogMsg = 'Get Output Data for non-DEV Envoirments'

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
				Field6
			)   
			
			Select 

			@intJobID,						-- mapJobID                      
			@intJobRunLogID,				-- mapJobRunLogID          
			0,								-- mapDirectionFlag                      
			@intSystemID,					-- mapSystemID                      
			@intClientID,					-- mapClientID                                 
			'H' as mapRecordType,			-- mapRecordType                                   
			Null,							-- mapActionCode                      
			Null,							-- mapErrorCode  

			Field1,							-- KeyField1   
			Field4,							-- KeyField2  
			Field4,							-- KeyField3 

			Field1, Field2, Field3, Field4, Field5,
			'mapJobDataConfigID' as mapJobDataConfigID

			from #TmpHeaderRow 

			Union

			Select

			@intJobID,						-- mapJobID                      
			@intJobRunLogID,				-- mapJobRunLogID          
			0,								-- mapDirectionFlag                      
			@intSystemID,					-- mapSystemID                      
			@intClientID,					-- mapClientID  
			'D' as mapRecordType,			-- mapRecordType                                   
			Null,							-- mapActionCode                      
			Null,							-- mapErrorCode  

			UF.ManagerPositionNumber,		-- KeyField1   
			UF.Division,					-- KeyField2  
			UF.Division,					-- KeyField3  

			UF.ManagerPositionNumber,
			UF.STD_Policy,
			UF.LTD_Policy,
			UF.Division,
			UF.ReportGroup,
			cast(DC.mapJobDataConfigID as Varchar)

			from #TmpUpdateFile UF
			
			Left Join Mapper_Config..mapJobDataConfig DC
				On UF.ManagerPositionNumber = DC.Field1
				and DC.mapJobID = @JL_TCS_JobID
				and DC.mapJobDataConfigDetailID = @JL_DataConfigDetailID

			Order by mapRecordType desc


		SET @varLogMsg = @varLogMsg + ' - ' + convert(varchar(6),@@rowcount) + ' rows updated.'
		EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	End 

	/****************************************************************** 
	If not Valid, report Error 
	*******************************************************************/ 
	If (@FlagInvalidHeading = 1) or (@FlagInvalidRows = 1) or (@FlagDuplicateDataInConfigTable = 1) or (@FlagDuplicateDataInFile = 1)  
	Begin 

		Set @varErrorMsg = ''
		
		IF @FlagInvalidHeading = 1
			Set @varErrorMsg = @varErrorMsg +  CHAR(13) + CHAR(10) + ' - Invalid Heading(s) found in the file.'	
		IF @FlagInvalidRows = 1
			Set @varErrorMsg = @varErrorMsg +  CHAR(13) + CHAR(10) + ' - Invalid Format(s) found in the file.'	
		IF @FlagDuplicateDataInConfigTable = 1
			Set @varErrorMsg = @varErrorMsg +  CHAR(13) + CHAR(10) + ' - Duplicate Data from the file, found in the Config Table.'	
		IF @FlagDuplicateDataInFile = 1
			Set @varErrorMsg = @varErrorMsg +  CHAR(13) + CHAR(10) + ' - Duplicate Data found in the Load File.'	
		
		Set @varErrorMsg = @varErrorMsg +  CHAR(13) + CHAR(10) + CHAR(13) + CHAR(10) + ' Please review the Load file.'

		Update JEB
		Set JEB.Content = Replace(JEB.Content,'<!––ERROR MESSAGE––>',Replace(@varErrorMsg,CHAR(13)+CHAR(10), '</br>'))
		from mapJobsEmailBody JEB
		Join mapJobsEmailBodySubjectToMappings EM
		On EM.mapJobsId = @intJobID
		And EM.eeEmailTypesID = 5 
		And EM.emailBodyID = JEB.emailBodyID 

		set @varErrorMsg = 'Config Table Update FAILED! ' +  @varErrorMsg
		SET @varLogMsg = @varErrorMsg
		EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	
		RaisError(@varErrorMsg, 16, 1) 
	End 

End 

Drop Table #TmpUpdateFile
Drop Table #TmpHeaderRow
Drop Table #CurrentDataConfig1
Drop Table #CurrentDataConfig2
Drop Table #CurrentDataConfig3

END Try 
/********************************************************************************************** 
**********************************************************************************************/ 

Begin Catch 
 
  --Get the SP Name 
SELECT @varSPName = OBJECT_NAME(@@PROCID)
 
 -- Store the Error Message in the var 
 Select @varMessage = 
  Case  
   When @varErrorMsg IS NOT NULL Then @varErrorMsg
   Else 'General Error at ' + Cast(@intError as varchar) 
  End 
 
 --This will Raise the Error with the SP Name :: Error Message Set Above 
 Set @varMessage = @varSPName + ' :: ' + CHAR(13) + CHAR(10) + CHAR(13) + CHAR(10) + ISNULL(@varMessage,'') + CHAR(13) + CHAR(10) 
 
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
