Create Procedure stage.sp_TCS_JobLogic_MedNaxServices_T01 (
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

	Authors : Jay December 3, 2018 TASK0300520
	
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

	SET @intClientID = 20019
	SET @intJobID = 1449
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/
	
	Set @varStoredProc = 'sp_TCS_JobLogic_MedNaxServices_T01'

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
		AND JDC.mapJobDataConfigDetailID = 220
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
				AND JDC.mapJobDataConfigDetailID = 220
				AND JDC.ActiveConfiguration = 1
				AND JDC.Field1 = DIOG.Field20
				AND JDC.Field2 = DIOG.Field22
				And JDC.Field2 <> '*'

	Where COVA.mapJobID = @intJobID
		AND COVA.Product = 'LTD'
		AND COVA.Division = '0999'
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	--- This code will match on the current mapping which is for Locations other than 'FAA', where the Department is not defaulted
	Update COVB
		Set COVB.Product = JDC.Field5,
			COVB.Policy = JDC.Field6,
			COVB.Division = JDC.Field7,
			COVB.PolicyEligibilityGroupClass = JDC.Field8,
			COVB.Choice = JDC.Field9,
			COVB.EmployeePostTaxContribution = JDC.Field10
	From DataIOTCSCoverage COVB
		Inner JOIN DataIOGeneric_200 DIOG
			On DIOG.mapJobID = COVB.mapJobID
				AND DIOG.Field5 = COVB.EmployeeID
		Inner Join #TmpLTD_Config JDC
			On JDC.mapJobID = COVB.mapJobID
				AND JDC.mapJobDataConfigDetailID = 220
				AND JDC.ActiveConfiguration = 1
				AND JDC.Field1 = DIOG.Field20
				AND DIOG.Field21 LIKE '%' + JDC.Field3 + '-%'
				And JDC.Field3 <> '*'
				AND JDC.Field4 = DIOG.Field50
	Where COVB.mapJobID = @intJobID
		AND COVB.Product = 'LTD'
		AND COVB.Division = '0999'
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	
		--- This code will match on the current mapping which is for Locations other than 'FAA', where the Department is defaulted
	Update COVD
		Set COVD.Product = JDC.Field5,
			COVD.Policy = JDC.Field6,
			COVD.Division = JDC.Field7,
			COVD.PolicyEligibilityGroupClass = JDC.Field8,
			COVD.Choice = JDC.Field9,
			COVD.EmployeePostTaxContribution = JDC.Field10
	From DataIOTCSCoverage COVD
		Inner JOIN DataIOGeneric_200 DIOG
			On DIOG.mapJobID = COVD.mapJobID
				AND DIOG.Field5 = COVD.EmployeeID
		Inner Join #TmpLTD_Config JDC
			On JDC.mapJobID = COVD.mapJobID
				AND JDC.mapJobDataConfigDetailID = 220
				AND JDC.ActiveConfiguration = 1
				AND JDC.Field1 = DIOG.Field20
				-- AND DIOG.Field21 LIKE '%' + JDC.Field3 + '-%'
				And JDC.Field3 = '*'
				AND JDC.Field4 = DIOG.Field50
	Where COVD.mapJobID = @intJobID
		AND COVD.Product = 'LTD'
		AND COVD.Division = '0999'
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
		
	--- This code will set the deaults when no match was found above
	Update COVC
		Set COVC.Product = JDC.Field5,
			COVC.Policy = JDC.Field6,
			COVC.Division = JDC.Field7,
			COVC.PolicyEligibilityGroupClass = JDC.Field8,
			COVC.Choice = JDC.Field9,
			COVC.EmployeePostTaxContribution = JDC.Field10
	From DataIOTCSCoverage COVC
		Inner JOIN DataIOGeneric_200 DIOG
			On DIOG.mapJobID = COVC.mapJobID
				AND DIOG.Field5 = COVC.EmployeeID
		Inner Join #TmpLTD_Config JDC
			On JDC.mapJobID = COVC.mapJobID
				AND JDC.mapJobDataConfigDetailID = 220
				AND JDC.ActiveConfiguration = 1
				AND JDC.Field1 = '*'
				AND JDC.Field2 = '*'
				AND JDC.Field3 = '*'
				AND JDC.Field4 = DIOG.Field50
	Where COVC.mapJobID = @intJobID
		AND COVC.Product = 'LTD'
		AND COVC.Division = '0999'
			   				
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
		AND JDC.mapJobDataConfigDetailID = 221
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
				AND JDC.mapJobDataConfigDetailID = 221
				AND JDC.ActiveConfiguration = 1
				AND JDC.Field1 = DIOG.Field20
				AND JDC.Field2 = DIOG.Field22
				And JDC.Field2 <> '*'
				AND JDC.Field4 = DIOG.Field52
	Where COV.mapJobID = @intJobID
		AND COV.Product = 'STD'
		AND COV.Division = '0999'
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
		
	--- This code will match on the current mapping which is for Locations other than 'FAA'
	Update COV1
		Set COV1.Product = JDC.Field5,
			COV1.Policy = JDC.Field6,
			COV1.Division = JDC.Field7,
			COV1.PolicyEligibilityGroupClass = JDC.Field8,
			COV1.Choice = JDC.Field9,
			COV1.EmployeePostTaxContribution = JDC.Field10
	From DataIOTCSCoverage COV1
		Inner JOIN DataIOGeneric_200 DIOG
			On DIOG.mapJobID = COV1.mapJobID
				AND DIOG.Field5 = COV1.EmployeeID
		Inner Join #TmpASO_STD_Config JDC
			On JDC.mapJobID = COV1.mapJobID
				AND JDC.mapJobDataConfigDetailID = 221
				AND JDC.ActiveConfiguration = 1
				AND JDC.Field1 = DIOG.Field20
				AND DIOG.Field21 LIKE '%' + JDC.Field3 + '-%'
				And JDC.Field3 <> '*'
				AND JDC.Field4 = DIOG.Field52
	Where COV1.mapJobID = @intJobID
		AND COV1.Product = 'STD'
		AND COV1.Division = '0999'
	

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


	--- This code will match on the current mapping which is for Locations other than 'FAA', where the Department is defaulted
	Update COVD
		Set COVD.Product = JDC.Field5,
			COVD.Policy = JDC.Field6,
			COVD.Division = JDC.Field7,
			COVD.PolicyEligibilityGroupClass = JDC.Field8,
			COVD.Choice = JDC.Field9,
			COVD.EmployeePostTaxContribution = JDC.Field10
	From DataIOTCSCoverage COVD
		Inner JOIN DataIOGeneric_200 DIOG
			On DIOG.mapJobID = COVD.mapJobID
				AND DIOG.Field5 = COVD.EmployeeID
		Inner Join #TmpASO_STD_Config JDC
			On JDC.mapJobID = COVD.mapJobID
				AND JDC.mapJobDataConfigDetailID = 221
				AND JDC.ActiveConfiguration = 1
				AND JDC.Field1 = DIOG.Field20
				-- AND DIOG.Field21 LIKE '%' + JDC.Field3 + '-%'
				And JDC.Field3 = '*'
				AND JDC.Field4 = DIOG.Field52
	Where COVD.mapJobID = @intJobID
		AND COVD.Product = 'STD'
		AND COVD.Division = '0999'
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	--- This code will set to deaults when no match was found above
	Update COV6
		Set COV6.Product = JDC.Field5,
			COV6.Policy = JDC.Field6,
			COV6.Division = JDC.Field7,
			COV6.PolicyEligibilityGroupClass = JDC.Field8,
			COV6.Choice = JDC.Field9,
			COV6.EmployeePostTaxContribution = JDC.Field10
	From DataIOTCSCoverage COV6
		Inner JOIN DataIOGeneric_200 DIOG
			On DIOG.mapJobID = COV6.mapJobID
				AND DIOG.Field5 = COV6.EmployeeID
		Inner Join #TmpASO_STD_Config JDC
			On JDC.mapJobID = COV6.mapJobID
				AND JDC.mapJobDataConfigDetailID = 221
				AND JDC.ActiveConfiguration = 1
				AND JDC.Field1 = '*'
				AND JDC.Field2 = '*'
				AND JDC.Field3 = '*'
				AND JDC.Field4 = DIOG.Field52
	Where COV6.mapJobID = @intJobID
		AND COV6.Product = 'STD'
		AND COV6.Division = '0999'
		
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
		AND JDC.mapJobDataConfigDetailID = 224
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
				AND JDC.mapJobDataConfigDetailID = 224
				AND JDC.ActiveConfiguration = 1
				AND JDC.Field1 = DIOG.Field20
				AND JDC.Field2 = DIOG.Field22
				And JDC.Field2 <> '*'
				AND JDC.Field4 = DIOG.Field52
	Where COV2.mapJobID = @intJobID
		AND COV2.Product = 'STD'
		AND COV2.Division = '0999'
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	
	--- This code will match on the current mapping which is for Locations other than 'FAA'
	Update COV3
		Set COV3.Product = JDC.Field5,
			COV3.Policy = JDC.Field6,
			COV3.Division = JDC.Field7,
			COV3.PolicyEligibilityGroupClass = JDC.Field8,
			COV3.Choice = JDC.Field9,
			COV3.EmployeePostTaxContribution = JDC.Field10
	From DataIOTCSCoverage COV3
		Inner JOIN DataIOGeneric_200 DIOG
			On DIOG.mapJobID = COV3.mapJobID
				AND DIOG.Field5 = COV3.EmployeeID
		Inner Join #TmpFI_STD_Config JDC
			On JDC.mapJobID = COV3.mapJobID
				AND JDC.mapJobDataConfigDetailID = 224
				AND JDC.ActiveConfiguration = 1
				AND JDC.Field1 = DIOG.Field20
				AND DIOG.Field21 LIKE '%' + JDC.Field3 + '-%'
				And JDC.Field3 <> '*'
				AND JDC.Field4 = DIOG.Field52
	Where COV3.mapJobID = @intJobID
		AND COV3.Product = 'STD'
		AND COV3.Division = '0999'
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	
	--- This code will match on the current mapping which is for Locations other than 'FAA'
	Update COV3
		Set COV3.Product = JDC.Field5,
			COV3.Policy = JDC.Field6,
			COV3.Division = JDC.Field7,
			COV3.PolicyEligibilityGroupClass = JDC.Field8,
			COV3.Choice = JDC.Field9,
			COV3.EmployeePostTaxContribution = JDC.Field10
	From DataIOTCSCoverage COV3
		Inner JOIN DataIOGeneric_200 DIOG
			On DIOG.mapJobID = COV3.mapJobID
				AND DIOG.Field5 = COV3.EmployeeID
		Inner Join #TmpFI_STD_Config JDC
			On JDC.mapJobID = COV3.mapJobID
				AND JDC.mapJobDataConfigDetailID = 224
				AND JDC.ActiveConfiguration = 1
				AND JDC.Field1 = DIOG.Field20
				--AND DIOG.Field21 LIKE '%' + JDC.Field3 + '-%'
				And JDC.Field3 = '*'
				AND JDC.Field4 = DIOG.Field52
	Where COV3.mapJobID = @intJobID
		AND COV3.Product = 'STD'
		AND COV3.Division = '0999'
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
		
	--- This code will set the default when no match found above
	Update COV7
		Set COV7.Product = JDC.Field5,
			COV7.Policy = JDC.Field6,
			COV7.Division = JDC.Field7,
			COV7.PolicyEligibilityGroupClass = JDC.Field8,
			COV7.Choice = JDC.Field9,
			COV7.EmployeePostTaxContribution = JDC.Field10
	From DataIOTCSCoverage COV7
		Inner JOIN DataIOGeneric_200 DIOG
			On DIOG.mapJobID = COV7.mapJobID
				AND DIOG.Field5 = COV7.EmployeeID
		Inner Join #TmpFI_STD_Config JDC
			On JDC.mapJobID = COV7.mapJobID
				AND JDC.mapJobDataConfigDetailID = 224
				AND JDC.ActiveConfiguration = 1
				AND JDC.Field1 = '*'
				AND JDC.Field2 = '*'
				AND JDC.Field3 = '*'
				AND JDC.Field4 = DIOG.Field52
	Where COV7.mapJobID = @intJobID
		AND COV7.Product = 'STD'
		AND COV7.Division = '0999'
		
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
		AND JDC.mapJobDataConfigDetailID = 219
		AND JDC.ActiveConfiguration = 1

	SET @varLogMsg = 'Update FMLA Records'  
	
	--- This code will match on the current mapping which is for the Practice of SANFRA or SANFRC
	Update FML2A
		Set FML2A.ReportingGroup = JDC.Field5
	From DataIOTCSFMLA2 FML2A
		Inner JOIN DataIOGeneric_200 DIOG
			On DIOG.mapJobID = FML2A.mapJobID
				AND DIOG.Field5 = FML2A.EmployeeID
		Inner Join #TmpFMLA_Config JDC
			On JDC.mapJobID = FML2A.mapJobID
				AND JDC.mapJobDataConfigDetailID = 219
				AND JDC.ActiveConfiguration = 1
				AND JDC.Field1 = DIOG.Field46
				and JDC.Field1 <> '*'
	Where FML2A.mapJobID = @intJobID
		AND FML2A.ReportingGroup = '099999'
		   				
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
		
	--- This code will match on the current mapping which is for the Location of 'FAA'
	Update FML2B
		Set FML2B.ReportingGroup = JDC.Field5
	From DataIOTCSFMLA2 FML2B
		Inner JOIN DataIOGeneric_200 DIOG
			On DIOG.mapJobID = FML2B.mapJobID
				AND DIOG.Field5 = FML2B.EmployeeID
		Inner Join #TmpFMLA_Config JDC
			On JDC.mapJobID = FML2B.mapJobID
				AND JDC.mapJobDataConfigDetailID = 219
				AND JDC.ActiveConfiguration = 1
				AND JDC.Field2 = DIOG.Field20
				AND JDC.Field3 = DIOG.Field22
				and JDC.Field3 <> '*'
	Where FML2B.mapJobID = @intJobID
		AND FML2B.ReportingGroup = '099999'
	   				
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

--- This code will match on the current mapping which is for Locations other than 'FAA'
	Update FML2C
		SET FML2C.ReportingGroup = JDC.Field5
	From DataIOTCSFMLA2 FML2C
		Inner JOIN DataIOGeneric_200 DIOG
			On DIOG.mapJobID = FML2C.mapJobID
				AND DIOG.Field5 = FML2C.EmployeeID
		Inner Join #TmpFMLA_Config JDC
			On JDC.mapJobID = FML2C.mapJobID
				AND JDC.mapJobDataConfigDetailID = 219
				AND JDC.ActiveConfiguration = 1
				AND JDC.Field2 = DIOG.Field20
				AND DIOG.Field21 LIKE '%' + JDC.Field4 + '-%'
				and JDC.Field4 <> '*'
		Where FML2C.mapJobID = @intJobID
		AND FML2C.ReportingGroup = '099999'
	   				
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	--- This code will match on the current mapping which is for Locations other than 'FAA'
	Update FML2C
		SET FML2C.ReportingGroup = JDC.Field5
	From DataIOTCSFMLA2 FML2C
		Inner JOIN DataIOGeneric_200 DIOG
			On DIOG.mapJobID = FML2C.mapJobID
				AND DIOG.Field5 = FML2C.EmployeeID
		Inner Join #TmpFMLA_Config JDC
			On JDC.mapJobID = FML2C.mapJobID
				AND JDC.mapJobDataConfigDetailID = 219
				AND JDC.ActiveConfiguration = 1
				AND JDC.Field2 = DIOG.Field20
				--AND DIOG.Field21 LIKE '%' + JDC.Field4 + '-%'
				and JDC.Field1 = '*'
				and JDC.Field3 = '*'
				and JDC.Field4 = '*'
		Where FML2C.mapJobID = @intJobID
		AND FML2C.ReportingGroup = '099999'
	   				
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

go
dba.stagetodbo
go
