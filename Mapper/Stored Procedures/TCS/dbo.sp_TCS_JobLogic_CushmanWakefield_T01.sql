Create Procedure stage.sp_TCS_JobLogic_CushmanWakefield_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for CushmanWakefield

	Inputs : ClientID
	JobID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Jay Buckley December 16, 2016 QC#206992

	History : Jay Buckley July 24, 2018 - TASK0263904
				Exclude reporting group 000017 from NY DBL Coverage
			Jay Buckley March 7, 2019 - TASK0322159
				Changing SP to stop erroring out the Header and Trail as this SP will be used
				for both Cushman & Wakefield and CW Services to create individual TCS formatted 
				files for each. Addtional code added to update the TCS Customer Number.
			Jay Buckley December 4, 2019 - TASK0396741
				Changing SP to update Field12 on DataIOGeneric to remove charaters after the '-'
				This field is used to match the JobDataConfig table.
			Jay Buckley 12/31/2021 testing GIT changes
						
			
	Notes :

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
	
	Set @varStoredProc = 'sp_TCS_JobLogic_CushmanWakefield_T01'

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
	
	/******************************************************************          
	  Update Timestamp in Header          
	*******************************************************************/           
	/*	Jay Buckley 3/2019 - no longer error out the Header
	SET @varLogMsg = 'Update Header - Error Top Header'
	UPDATE TOP (1) Header  
	Set mapErrorCode = 99  
		FROM DataIOTCSHeader Header  
	WHERE Header.mapClientID = @intClientID
		AND Header.mapJobID = @intJobID  
		AND Header.mapDirectionFlag = 0  
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
	*/
	
	SET @varLogMsg = 'Update Header - Timestamp Update'
	UPDATE Header1           
	SET ProcessDateTime = CONVERT(varchar(26), CURRENT_TIMESTAMP, 121) + '000',
		@intCustomerNumber = ME.SourceExternalID,	--- Jay 3/2019
		CustomerNumber = @intCustomerNumber,		--- Jay 3/2019
		CustomerName = ME.EmployerName				--- Jay 3/2019
		FROM DataIOTCSHeader Header1
			Inner Join mapEmployers ME				--- Jay 3/2019
				On ME.mapEmployersID = @intClientID	--- Jay 3/2019
	WHERE Header1.mapClientID = @intClientID          
		AND Header1.mapJobID = @intJobID          
		AND Header1.mapDirectionFlag = 0
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg          
	
	/******************************************************************
	Create DBL Coverage record when the employee has a work state of NY
	*******************************************************************/
	
	Set @varLogMsg = 'Create Coverage - for EEs with work state of NY'

	Insert Into DataIOTCSCoverage (
		mapDataChangeDate,
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		RecordType,
		CustomerNumber,
		EmployeeID,
		Product,
		Policy,
		Division,
		PolicyEligibilityGroupClass,
		Choice,
		EffectiveDateofEmployeeCoverage,
		CoverageTerminationDate,
		Earnings,
		EarningsPeriod,
		EmployeePostTaxContribution)
	Select Distinct
		GetDate (),
		@intJobID,
		@intJobRunLogID,
		0,
		@intSystemID,
		@intClientID,
		'03',
		@intCustomerNumber,
		/*Demo.CustomerNumber,*/
		Demo.EmployeeID,			-- EmployeeID
		'0008',					-- Product,
		---'00909142',												--- Jay 3/2019
		CASE														--- Jay 3/2019
			WHEN @intClientID = '22218' THEN '00640328'				-- Policy, --- Jay 3/2019 for CW Services
			ELSE '00909142'											--- Jay 31/2099
		END,														--- Jay 3/2019
		Case					-- Division
			When Right(ReportingGroup,4) = '9999' Then
				'0999'
			Else
				Right(ReportingGroup,4)
		End,
		'001',					-- PolicyEligibilityGroupClass,
		'01',					-- Choice,
		Case					-- EffectiveDateofEmployeeCoverage,
			When SUBSTRING(HireDate, 7,4) + SUBSTRING(HireDate, 1,2) + SUBSTRING(HireDate, 4,2)
					> '20170101' 
				Then Convert(VarChar,Cast(Demo.HireDate As DateTime),101)
			Else '01/01/2017'
		End,	
		EmploymentTerminationDate,		-- CoverageTerminationDate,
		'00000100',				-- Earnings,
		'WK ',					-- EarningsPeriod,
		'012500'				-- EmployeePostTaxContribution
	From DataIOTCSDemo Demo
		Inner Join DataIOTCSFMLA2 FML2
			On FML2.mapJobID = @intJobID
				AND FML2.mapDirectionFlag = 1
				AND FML2.EmployeeID = Demo.EmployeeID	
	WHERE Demo.mapJobID = @intJobID
		AND Demo.mapDirectionFlag = 1
		AND WorkStateProvince = 'NY'
		/* TASK0263904 Jay Buckley 7/24/2018 exclude NYDBL for Report Group 17 U*/
		AND FML2.ReportingGroup <> '000017'
		
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	
	/******************************************************************
	Update DataIOGeneic to add cents to Salary for ease in the next section.
	******************************************************************/
	SET @varLogMsg = 'Update DataIOGeneric - Correcting Salary info'
	UPDATE Gen1
		Set Gen1.Field26 = cast(Gen1.Field26 as decimal(11,2))
	From DataIOGeneric Gen1
	Where Gen1.mapJobID = @intJobID
		AND UPPER(Gen1.Field1) <> 'EMPLOYER ASSIGNED ID'
		
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	
	/******************************************************************
	Create STD & LTD Coverage record 
		This is done when there is a record on the mercer file
		when there is a match between ADP and Mercer
		and the infromation is found on mapJobDataConfig	
	******************************************************************/
	
	Set @varLogMsg = 'Create Coverage - for EEs on Mercer file'
		
	Insert Into DataIOTCSCoverage (
		mapDataChangeDate,
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		RecordType,
		CustomerNumber,
		EmployeeID,
		Product,
		Policy,
		Division,
		PolicyEligibilityGroupClass,
		Choice,
		EffectiveDateofEmployeeCoverage,
		CoverageTerminationDate,
		Earnings,
		EarningsPeriod,
		EmployeePostTaxContribution)
	Select Distinct
		GetDate (),
		@intJobID,
		@intJobRunLogID,
		0,
		@intSystemID,
		@intClientID,
		'03',
		@intCustomerNumber,
		/*Demo1.CustomerNumber,						-- CustomerNumber */
		---Generic.Field2,							-- EmployeeID
		Demo1.EmployeeID,				--- Jay Buckley 12/5/2019
		carSKPrdPEG.Field5,						-- Product,
		carSKPrdPEG.Field6,						-- Policy,
		carSKPrdPEG.Field7,						-- Division
		carSKPrdPEG.Field8,						-- PolicyEligibilityGroupClass,
		carSKPrdPEG.Field9,						-- Choice,
		Convert(VarChar,Cast(Generic.Field23 As DateTime),101),		-- EffectiveDateofEmployeeCoverage,
		Case 
			When Generic.Field25 <> 'NULL' 
				THEN Convert(VarChar,Cast(Generic.Field25 As DateTime),101)
			ELSE
				NULL
		End,
										-- CoverageTerminationDate,
		Case								-- Earnings,
			When carSKPrdPEG.Field12 <> 'Y' Then
			Case
				When carSKPrdPEG.Field10 = 'WK'
					Then Replace(Right('000000000'+ Convert(Varchar,Cast(Generic.Field26 as Money)/52),9),'.','')
					Else Replace(Right('000000000'+ Convert(Varchar,Cast(Generic.Field26 as Money)/12),9),'.','')
			End
				Else '00000000'
		End,
		carSKPrdPEG.Field10,						-- EarningsPeriod,
		carSKPrdPEG.Field11						-- EmployeePostTaxContribution
	From DataIOGeneric Generic
	INNER JOIN DataIOTCSDemo Demo1
			On Demo1.mapJobID = @intJobID
			AND Demo1.mapDirectionFlag = 1
			---AND Demo1.EmployeeID = Generic.Field2 Jay Buckley 12/5/2019
			AND Demo1.EmployeeTaxPayerID = Generic.Field2		--- Jay Buckley 12/5/2019
	INNER JOIN mapJobDataConfig carSKPrdPEG
			On Generic.mapJobID = carSKPrdPEG.mapJobID
			AND carSKPrdPEG.ActiveConfiguration = 1
		--	And carSKPrdPEG.Field1 = Generic.Field12		12/4/2019 commented this out and added next 5 lines
			And carSKPrdPEG.Field1 = 
			CASE
				When Generic.Field12 LIKE '%-%' Then SUBSTRING(Generic.Field12,1,CHARINDEX('-',Generic.Field12,1) - 1)
				Else Generic.Field12
			END
			And carSKPrdPeg.Field2 = Generic.Field20
			And DATEDIFF(dd, convert(datetime,Demo1.HireDate), @dteRunDate)/365.0 < carSKPrdPeg.Field4
			And DATEDIFF(dd, convert(datetime,Demo1.HireDate), @dteRunDate)/365.0 >= carSKPrdPeg.Field3
	   	WHERE Generic.mapJobID = @intJobID
	   		AND UPPER(Generic.Field1) <> 'EMPLOYER ASSIGNED ID'
	   		AND LEN(Demo1.HireDate) = 10
	   		AND Demo1.HireDate between '01/01/1900' and '12/31/2099'
				
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
		
	/******************************************************************                                                                        
	  Update Coverage record to error out Choice 01 when there is an 02
	*******************************************************************/    
	SET @varLogMsg = 'Update Coverage - Error Choice 01 When matching 02'
	UPDATE Cover1  
	Set mapErrorCode = 99  
		FROM DataIOTCSCoverage Cover1
	WHERE Cover1.mapClientID = @intClientID
		AND Cover1.mapJobID = @intJobID  
		AND Cover1.mapDirectionFlag = 0
		AND Cover1.Choice = '01' 
		AND Exists (Select Cover2.EmployeeID from DataIOTCSCoverage Cover2
			WHERE Cover2.mapClientID = @intClientID
				AND Cover2.mapJobID = @intJobID  
				AND Cover2.mapDirectionFlag = 0
				AND Cover2.EmployeeID = Cover1.EmployeeID
				AND Cover2.Product = Cover1.Product
				AND Cover2.Policy = Cover1.Policy
				AND Cover2.Division = Cover1.Division
				AND Cover2.PolicyEligibilityGroupClass = Cover1.PolicyEligibilityGroupClass
				AND Cover2.Choice = '02')
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	
	/******************************************************************                                                                        
	  Temporary code to update Hours Worked in the Past 12 Months
	*******************************************************************/    

	SET @varLogMsg = 'Temp Code - Update Hours Worked'
		UPDATE FMLA
			Set HoursWorkedInPast12Months = Right('000000' + HoursWorkedInPast12Months,6)
	FROM DataIOTCSFMLA2 FMLA
	WHERE FMLA.mapClientID = @intClientID
		AND FMLA.mapJobID = @intJobID  
		AND FMLA.mapDirectionFlag = 0 
	
	/******************************************************************                                                                        
	  Temporary code to error out any EEs and assiocated records with CA contry code
	*******************************************************************/    
	SET @varLogMsg = 'Temp Code - Error Demo records for CA Country'
	UPDATE Demo  
		Set Demo.mapErrorCode = 99  
	FROM DataIOTCSDemo Demo
	WHERE Demo.mapClientID = @intClientID
		AND Demo.mapJobID = @intJobID  
		AND Demo.mapDirectionFlag = 0 
		AND Demo.CountryCode = 'CA'
		
	SET @varLogMsg = 'Temp Code - Error Cov records for CA Country'
	UPDATE Cover3  
		Set Cover3.mapErrorCode = 99  
	FROM DataIOTCSCoverage Cover3
		Inner Join DataIOTCSDemo Demo1
			On Demo1.mapJobID = @intJobID
				AND Demo1.mapDirectionFlag = 1
				AND Demo1.EmployeeID = Cover3.EmployeeID
	WHERE Cover3.mapClientID = @intClientID
		AND Cover3.mapJobID = @intJobID  
		AND Cover3.mapDirectionFlag = 0 
		AND Cover3.EmployeeID = Demo1.EmployeeID
		AND Demo1.CountryCode = 'CA'

	SET @varLogMsg = 'Temp Coede - Error FML1 records for CA Country'
	UPDATE FML1  
		Set FML1.mapErrorCode = 99  
	FROM DataIOTCSFMLA1 FML1
		Inner Join DataIOTCSDemo Demo2
			On Demo2.mapJobID = @intJobID
				AND Demo2.mapDirectionFlag = 1
				AND Demo2.EmployeeID = FML1.EmployeeID	
	WHERE FML1.mapClientID = @intClientID
		AND FML1.mapJobID = @intJobID  
		AND FML1.mapDirectionFlag = 0 
		AND FML1.EmployeeID = Demo2.EmployeeID
		AND Demo2.CountryCode = 'CA'

	SET @varLogMsg = 'Temp Coede - Error FML2 records for CA Country'
	UPDATE FML2  
		Set FML2.mapErrorCode = 99  
	FROM DataIOTCSFMLA2 FML2
		Inner Join DataIOTCSDemo Demo3
			On Demo3.mapJobID = @intJobID
				AND Demo3.mapDirectionFlag = 1
				AND Demo3.EmployeeID = FML2.EmployeeID	
	WHERE FML2.mapClientID = @intClientID
		AND FML2.mapJobID = @intJobID  
		AND FML2.mapDirectionFlag = 0 
		AND FML2.EmployeeID = Demo3.EmployeeID
		AND Demo3.CountryCode = 'CA'

	/******************************************************************                                                                        
	  Update Trailer Counts                                                                        
	*******************************************************************/    
	/*	Jay Buckley 3/2019 - no longer error out the Trailer
	SET @varLogMsg = 'Update Trailer - Error Top Trailer'
	UPDATE TOP (1) Trailer  
		Set mapErrorCode = 99  
		FROM DataIOTCSTrailer Trailer  
	 	WHERE Trailer.mapClientID = @intClientID
	 		AND Trailer.mapJobID = @intJobID  
	  		AND Trailer.mapDirectionFlag = 0
				*/
	  	 	                                                                        
	SET @varLogMsg = 'Update Trailer - Counts Update'
	EXEC sp_TCS_DataIO_Update_TrailerCounts @intClientID, @intJobID, @intJobRunLogID                                                
	                                                 
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg              	
		
	/******************************************************************                                                                        
	  Update Demo, Coverage, Deduction, FMLA1 & FMLA2 with 
	  correct customer number
	*******************************************************************/
	SET @varLogMsg = 'Update Demo CustomerNumber'
	Update DataIOTCSDemo
		Set CustomerNumber = @intCustomerNumber
	Where mapClientID = @intClientID
		AND mapJobID = @intJobID
		AND mapDirectionFlag = 0

	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
		
	SET @varLogMsg = 'Update Coverage CustomerNumber'
	Update DataIOTCSCoverage
		Set CustomerNumber = @intCustomerNumber
	Where mapClientID = @intClientID
		AND mapJobID = @intJobID
		AND mapDirectionFlag = 0

	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
	
	SET @varLogMsg = 'Update Deduction CustomerNumber'
	Update DataIOTCSDeduction
		Set CustomerNumber = @intCustomerNumber
	Where mapClientID = @intClientID
		AND mapJobID = @intJobID
		AND mapDirectionFlag = 0

	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
		
	SET @varLogMsg = 'Update FMLA1 CustomerNumber'
	Update DataIOTCSFMLA1
		Set CustomerNumber = @intCustomerNumber
	Where mapClientID = @intClientID
		AND mapJobID = @intJobID
		AND mapDirectionFlag = 0

	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
	
	SET @varLogMsg = 'Update FMLA2 CustomerNumber'
	Update DataIOTCSFMLA2
		Set CustomerNumber = @intCustomerNumber
	Where mapClientID = @intClientID
		AND mapJobID = @intJobID
		AND mapDirectionFlag = 0

	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
	
	SET @varLogMsg = 'Update Trailer CustomerNumber'
	Update DataIOTCSTrailer
		Set CustomerNumber = @intCustomerNumber
	Where mapClientID = @intClientID
		AND mapJobID = @intJobID
		AND mapDirectionFlag = 0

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