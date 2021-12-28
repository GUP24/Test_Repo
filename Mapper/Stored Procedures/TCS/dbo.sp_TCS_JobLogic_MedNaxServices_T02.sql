Create Procedure stage.sp_TCS_JobLogic_MedNaxServices_T02 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for MedNax Services

	Inputs : ClientID
	JobID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Gopala December 30, 2020 TASK0494581  (replaces sp_TCS_JobLogic_MedNaxServices_T01)
	
	History : 
			
			
	Notes :

	*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)

	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)
	Declare @dteRunDate datetime

	/*
	Declare @intClientID int
	Declare @intJobID int
	Declare @intJobRunLogID int
	Declare @intTestMode int
	Declare @intAuditMode int
	Declare @intTrackChanges int

	SET @intClientID = 22197
	SET @intJobID = 6207
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/
	
	Set @varStoredProc = 'sp_TCS_JobLogic_MedNaxServices_T02'

	Begin Try
	
		/******************************************************************                                                                    
	
		  Set Run Date                                                                    
	
		*******************************************************************/                                                                     
		SET @varLogMsg = 'Set Run Date'                                                            

		EXEC sp_mapGetDBRegValue @intClientID,                                                           
			@intJobID,                                                           
			'JobRunDate',                           
			@vcRegValue OUTPUT                                                          
	
		IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)                                                          
		BEGIN                                                          
			SET @dteRunDate = CONVERT (VARCHAR(10),getdate(),101)                                                         
		END                                                
		ELSE                                                          
		BEGIN                                                       
			SET @dteRunDate = CONVERT(datetime, @vcRegValue)                                              
		END
		
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/******************************************************************
	Update LTD Coverage records
	******************************************************************/

	Select 
	JDC.mapJobID,
	JDC.mapJobDataConfigDetailID,
	JDC.ActiveConfiguration,
	JDC.Field1,
	JDC.Field2,
	JDC.Field3,
	JDC.Field4,
	JDC.Field5,
	JDC.Field6,
	JDC.Field7,
	JDC.Field8,
	JDC.Field9,
	JDC.Field10
	into #TmpLTD_Config
	from mapJobDataConfig JDC
	Where JDC.mapJobID = @intJobID
		AND JDC.mapJobDataConfigDetailID = 366
		AND JDC.ActiveConfiguration = 1
	

	SET @varLogMsg = 'Update LTD Coverage Records'

	--- This code will match on the current mapping which is for the Location of 'FAA'
	Update COVA
		Set COVA.Product = JDC.Field5,
			COVA.Policy = JDC.Field6,
			COVA.Division = JDC.Field7,
			COVA.PolicyEligibilityGroupClass = JDC.Field8,
			COVA.Choice = JDC.Field9,
			COVA.EmployeePostTaxContribution = JDC.Field10
	From DataIOTCSCoverage COVA
		Inner JOIN DataIOGeneric_200 DIOG
			On DIOG.mapJobID = COVA.mapJobID
				AND DIOG.Field5 = COVA.EmployeeID
		Inner Join #TmpLTD_Config JDC
			On JDC.mapJobID = COVA.mapJobID
				AND JDC.mapJobDataConfigDetailID = 366
				AND JDC.ActiveConfiguration = 1
				AND JDC.Field1 = DIOG.Field56
				AND JDC.Field4 = DIOG.Field50

	Where COVA.mapJobID = @intJobID
		AND COVA.Product = 'LTD'
		AND COVA.Division = '0999'
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	Drop table #TmpLTD_Config
	/******************************************************************
	Update ASO STD Coverage records
	******************************************************************/

	Select 
	JDC.mapJobID,
	JDC.mapJobDataConfigDetailID,
	JDC.ActiveConfiguration,
	JDC.Field1,
	JDC.Field2,
	JDC.Field3,
	JDC.Field4,
	JDC.Field5,
	JDC.Field6,
	JDC.Field7,
	JDC.Field8,
	JDC.Field9,
	JDC.Field10
	into #TmpASO_STD_Config
	from mapJobDataConfig JDC
	Where JDC.mapJobID = @intJobID
		AND JDC.mapJobDataConfigDetailID = 367
		AND JDC.ActiveConfiguration = 1

	SET @varLogMsg = 'Update ASO STD Coverage Records'

	--- This code will match on the current mapping which is for the Location of 'FAA'
	Update COV
		Set COV.Product = JDC.Field5,
			COV.Policy = JDC.Field6,
			COV.Division = JDC.Field7,
			COV.PolicyEligibilityGroupClass = JDC.Field8,
			COV.Choice = JDC.Field9,
			COV.EmployeePostTaxContribution = JDC.Field10
	From DataIOTCSCoverage COV
		Inner JOIN DataIOGeneric_200 DIOG
			On DIOG.mapJobID = COV.mapJobID
				AND DIOG.Field5 = COV.EmployeeID
		Inner Join #TmpASO_STD_Config JDC
			On JDC.mapJobID = COV.mapJobID
				AND JDC.mapJobDataConfigDetailID = 367
				AND JDC.ActiveConfiguration = 1
				AND JDC.Field1 = DIOG.Field56
				AND JDC.Field4 = DIOG.Field52
	Where COV.mapJobID = @intJobID
		AND COV.Product = 'STD'
		AND COV.Division = '0999'
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
		
	Drop table #TmpASO_STD_Config
	
	/******************************************************************
	Update FI STD Coverage records
	******************************************************************/

	Select 
	JDC.mapJobID,
	JDC.mapJobDataConfigDetailID,
	JDC.ActiveConfiguration,
	JDC.Field1,
	JDC.Field2,
	JDC.Field3,
	JDC.Field4,
	JDC.Field5,
	JDC.Field6,
	JDC.Field7,
	JDC.Field8,
	JDC.Field9,
	JDC.Field10
	into #TmpFI_STD_Config
	from mapJobDataConfig JDC
	Where JDC.mapJobID = @intJobID
		AND JDC.mapJobDataConfigDetailID = 365
		AND JDC.ActiveConfiguration = 1

	SET @varLogMsg = 'Update FI STD Coverage Records'

	--- This code will match on the current mapping which is for the Location of 'FAA'
	Update COV2
		Set COV2.Product = JDC.Field5,
			COV2.Policy = JDC.Field6,
			COV2.Division = JDC.Field7,
			COV2.PolicyEligibilityGroupClass = JDC.Field8,
			COV2.Choice = JDC.Field9,
			COV2.EmployeePostTaxContribution = JDC.Field10
	From DataIOTCSCoverage COV2
		Inner JOIN DataIOGeneric_200 DIOG
			On DIOG.mapJobID = COV2.mapJobID
				AND DIOG.Field5 = COV2.EmployeeID
		Inner Join #TmpFI_STD_Config JDC
			On JDC.mapJobID = COV2.mapJobID
				AND JDC.mapJobDataConfigDetailID = 365
				AND JDC.ActiveConfiguration = 1
				AND JDC.Field1 = DIOG.Field56
				AND JDC.Field4 = DIOG.Field52
	Where COV2.mapJobID = @intJobID
		AND COV2.Product = 'STD'
		AND COV2.Division = '0999'
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	Drop table #TmpFI_STD_Config
	/******************************************************************
	Update FMLA records with Reporting Group
	******************************************************************/

	Select 
	JDC.mapJobID,
	JDC.mapJobDataConfigDetailID,
	JDC.ActiveConfiguration,
	JDC.Field1,
	JDC.Field2,
	JDC.Field3,
	JDC.Field4,
	JDC.Field5,
	JDC.Field6,
	JDC.Field7,
	JDC.Field8,
	JDC.Field9,
	JDC.Field10
	into #TmpFMLA_Config
	from mapJobDataConfig JDC
	Where JDC.mapJobID = @intJobID
		AND JDC.mapJobDataConfigDetailID = 368
		AND JDC.ActiveConfiguration = 1

	SET @varLogMsg = 'Update FMLA Records'  
	
	--- This code will match on the current mapping which is for the Practice of Everyone
	Update FML2A
		Set FML2A.ReportingGroup = JDC.Field5
	From DataIOTCSFMLA2 FML2A
		Inner JOIN DataIOGeneric_200 DIOG
			On DIOG.mapJobID = FML2A.mapJobID
				AND DIOG.Field5 = FML2A.EmployeeID
		Inner Join #TmpFMLA_Config JDC
			On JDC.mapJobID = FML2A.mapJobID
				AND JDC.mapJobDataConfigDetailID = 368
				AND JDC.ActiveConfiguration = 1
				AND JDC.Field2 = DIOG.Field56
	Where FML2A.mapJobID = @intJobID
		AND FML2A.ReportingGroup = '099999'
		   				
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
		
	--- This code will match on the current mapping which is for the Practice of SANFRA or SANFRC
	Update FML2A
		Set FML2A.ReportingGroup = JDC.Field5
	From DataIOTCSFMLA2 FML2A
		Inner JOIN DataIOGeneric_200 DIOG
			On DIOG.mapJobID = FML2A.mapJobID
				AND DIOG.Field5 = FML2A.EmployeeID
		Inner Join #TmpFMLA_Config JDC
			On JDC.mapJobID = FML2A.mapJobID
				AND JDC.mapJobDataConfigDetailID = 368
				AND JDC.ActiveConfiguration = 1
				AND JDC.Field1 = DIOG.Field46
	Where FML2A.mapJobID = @intJobID
		   				
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	Drop table #TmpFMLA_Config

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
DBA.StageToDBO
Go
