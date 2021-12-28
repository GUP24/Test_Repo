Create Procedure stage.sp_TCS_JobLogic_TrilliumFlowTechnologies_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for Trillium Flow Technologies

	Inputs : ClientID
	JobID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Jay Buckley January 16, 2020 TASK0391967

	History : 
						
			
	Notes : This job was created by Karthikeyan. I have taken it over and now taking the Business Rules
			to create this SP

	*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)

	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)
	Declare @dteRunDate datetime
	Declare @intCustomerNumber INTEGER		--- Jay 3/2019

	/*
	Declare @intClientID int
	Declare @intJobID int
	Declare @intJobRunLogID int
	Declare @intTestMode int
	Declare @intAuditMode int
	Declare @intTrackChanges int

	SET @intClientID = 20019
	SET @intJobID = 1449
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/
	
	Set @varStoredProc = 'sp_TCS_JobLogic_TrilliumFlowTechnologies_T01'

	Begin Try
	
	/******************************************************************          
	  Get Customer Number from mapEmployers      
	*******************************************************************/           
	SET @varLogMsg = 'Get customer number from mapEmployers'
	
	Set @intCustomerNumber = (Select SourceExternalID From mapEmployers
							Where mapEmployersID = @intClientID)

	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
	
	/******************************************************************          
	  Update Header record         
	*******************************************************************/           
	SET @varLogMsg = 'Error out first Header record'

	UPDATE TOP (1) DataIOTCSHeader
		Set mapErrorCode = 99
	Where mapJobID = @intJobID
		AND mapDirectionFlag = 0
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   

	SET @varLogMsg = 'Update Header Number, name and timestamp'
	Update DataIOTCSHeader
		Set CustomerNumber = '330951177',
			ProcessDateTime = CONVERT(varchar(26), CURRENT_TIMESTAMP, 121) + '000',
			CustomerName = 'Trillium Flow Technologies'
	Where mapJobID = @intJobID
		AND mapDirectionFlag = 0

	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
		
	/******************************************************************                                                                        
	  Update Trailer Counts                                                                        
	*******************************************************************/
	---Kath's BR in case it is needed
	---update DataIOTCStrailer 
	---SET TotalIndividualBasicDataRecords=bTotalIndividualBasicDataRecords,
	---TotalCoverageRecords =bTotalCoverageRecords,
	---TotalPaymentDeductionRecords=bTotalPaymentDeductionRecords,
	---TotalFMLA2DataRecords=bTotalFMLA2DataRecords,
	---TotalFMLA1DataRecords=bTotalFMLA1DataRecords
	---from 
	---(select right('000000000'+cast(sum(cast(TotalIndividualBasicDataRecords as int)) as varchar),9) as bTotalIndividualBasicDataRecords
	---,right('0000000000'+cast(sum(cast(TotalCoverageRecords as int)) as varchar),10) as bTotalCoverageRecords
	---,right('000000000'+cast(sum(cast(TotalPaymentDeductionRecords as int)) as varchar),9) as bTotalPaymentDeductionRecords
	---,right('000000000'+cast(sum(cast(TotalFMLA2DataRecords as int)) as varchar),9) as bTotalFMLA2DataRecords
	---,right('000000000'+cast(sum(cast(TotalFMLA1DataRecords as int)) as varchar),9) as bTotalFMLA1DataRecords
	---from DataIOTCStrailer where
	---mapDirectionFlag=1 and mapJobID=@intJobID) t where mapDirectionFlag=0 and mapJobID=@intJobID
	
	SET @varLogMsg = 'Update Trailer - Counts Update'

	EXEC sp_TCS_DataIO_Update_TrailerCounts @intClientID, @intJobID, @intJobRunLogID                                                

	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg              	
		
	/******************************************************************                                                                        
	  Error out one Trailer record                                                                        
	*******************************************************************/
	SET @varLogMsg = 'Error out 1 trailer record'

	update DataIOTCStrailer 
		SET mapErrorCode = 99 
	where mapDirectionFlag=0 
		and mapJobID=@intJobID 
		and mapRecordID not in (
			select max(mapRecordID) 
			from DataIOTCStrailer 
			where mapDirectionFlag=0 
			and mapJobID=@intJobID)

			EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg              	
		
	/******************************************************************                                                                        
	  Update EE ID Type Demo record                                                                        
	*******************************************************************/
	SET @varLogMsg = 'Update Demo - EmployeeIDType'
	
	update DataIOTCSDemo 
		SET EmployeeIDType='SSN'
	where mapDirectionFlag=0 
		and mapJobID=@intJobID 
		and mapErrorCode is null
	
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	/******************************************************************                                                                        
	  Update Office Name FMLA2 record                                                                        
	*******************************************************************/
	SET @varLogMsg = 'Update FMLA2 - Office Name'

	update DataIOTCSfmla2 
		SET OfficeName = 'Trillium Flow Technologies' 
	where mapDirectionFlag=0 
		and mapJobID=@intJobID 
		and mapErrorCode is null
	
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg              	

	/******************************************************************                                                                        
	  Update Customer Number in all TCS tables                                                                        
	*******************************************************************/
	SET @varLogMsg = 'Update Demo - Customer Number'
		update DataIOTCSDemo 
		SET CustomerNumber=@intCustomerNumber
	where mapDirectionFlag=0 
		and mapJobID=@intJobID 
		and mapErrorCode is null
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
	
	SET @varLogMsg = 'Update Coverage - Customer Number'
	update DataIOTCSCoverage 
		SET CustomerNumber=@intCustomerNumber
	where mapDirectionFlag=0 
		and mapJobID=@intJobID 
		and mapErrorCode is null
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
	
	SET @varLogMsg = 'Update FMLA1 - Customer Number'
	update DataIOTCSFMLA1
		SET CustomerNumber=@intCustomerNumber
	where mapDirectionFlag=0 
		and mapJobID=@intJobID 
		and mapErrorCode is null
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
	
	SET @varLogMsg = 'Update FMLA2 - Customer Number'
	update DataIOTCSFMLA2
		SET CustomerNumber=@intCustomerNumber
	where mapDirectionFlag=0 
		and mapJobID=@intJobID 
		and mapErrorCode is null
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
	
	SET @varLogMsg = 'Update Trailer - Customer Number'
	update DataIOTCSTrailer
		SET CustomerNumber=@intCustomerNumber
	where mapDirectionFlag=0 
		and mapJobID=@intJobID 
		and mapErrorCode is null
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
	
		End Try
	
	Begin Catch
	
	--Get the SP Name from the SysObjects Table
	Select @varSPName = Name
	From SysObjects
	Where ID = @@PROCID

	-- Store the Error Message in the var
	Select @varMessage =
	Case @intError
		When 10 Then 'Error at ' + @varLogMsg
		Else 'General Error at #' + Cast(@intError as varchar)
	End

	--This will Raise the Error with the SP Name :: Error Message Set Above
	Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	/*************************************************************************
	Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0
	RaisError (@varMessage, 16, 1)

	End Catch
	
End
Go

Exec dba.stagetodbo
Go