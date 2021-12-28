Create Procedure stage.sp_TCS_JobLogic_Endurance_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for Endurance

	Inputs : ClientID
	JobID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Jay Buckley & Rachel Farris December 14, 2016 QC#206941

	History : 
			TASK0241714 - Rachel Farris - 04/24/2018  Insert Coverage rows for 0469 if 0008 is passed
	Notes :

	*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)

	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)

	/*
	Declare @intClientID int
	Declare @intJobID int
	Declare @intJobRunLogID int
	Declare @intTestMode int
	Declare @intAuditMode int
	Declare @intTrackChanges int

	SET @intClientID = 22074
	SET @intJobID = 4110
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/
	
	Set @varStoredProc = 'sp_TCS_JobLogic_Endurance_T01'

	/******************************************************************          
	  Check to make sure Input file received is in correct format
	  If not generate error and email CR&A
	******************************************************************/          
	/****** commetning out error checking routine as it isn't fully working
	SET @varLogMsg = 'Checking Header Record on FMLA file' 
	
	Declare @varFld1 varchar(50)
	Declare @varFld2 varchar(50)
	Declare @varFld3 varchar(50)
	Declare @varFld4 varchar(50)
	Declare @varFld5 varchar(50)
	Declare @varFld6 varchar(50)
	Declare @varFld7 varchar(50)
	Declare @varFld8 varchar(50)
	Declare @varFld9 varchar(50)
	Declare @varFld10 varchar(50)
	Declare @varFld11 varchar(50)
	Declare @varFld12 varchar(50)
	Declare @varFld13 varchar(50)
	Declare @varFld14 varchar(50)
	Declare @varFld15 varchar(50)
	Declare @varFld16 varchar(50)
	Declare @varFld17 varchar(50)
	Declare @varFld18 varchar(50)
	Declare @varFld19 varchar(50)
	Declare @varFld20 varchar(50)
	Declare @varFld21 varchar(50)
	Declare @varFld22 varchar(50)
	Declare @varFld23 varchar(50)
	Declare @varFld24 varchar(50)
	Declare @varFld25 varchar(50)
	Declare @varFld26 varchar(50)
	Declare @varFld27 varchar(50)

	
	If exists (Select top 1 * from DataIOGeneric DG1
		WHERE DG1.mapJobID = @intJobID
			AND DG1.Field1 = 'Customer Number'
			AND DG1.Field2 = 'Employee ID'
			AND DG1.Field3 = 'SSN'
			AND DG1.Field4 = 'FIRST NAME'
			AND DG1.Field5 = 'MIDDLE NAME'
			AND DG1.Field6 = 'LAST NAME'
			AND DG1.Field7 = 'ADDRESS_LN1'
			AND DG1.Field8 = 'ADDRESS_LN2'
			AND DG1.Field9 = 'CITY_NM'
			AND DG1.Field10 = 'STATE_CD'
			AND DG1.Field11 = 'ZIP_CD'
			AND DG1.Field12 = 'COUNTRY_CD'
			AND DG1.Field13 = 'Personnel Areakey'
			AND DG1.Field14 = 'DATE_OF_BIRTH'
			AND DG1.Field15 = 'GENDER'
			AND DG1.Field16 = 'Marital Status'
			AND DG1.Field17 = 'Occupation'
			AND DG1.Field18 = 'ADJUSTED_SERVICE'
			AND DG1.Field19 = 'TERMINATED_DATE'
			AND DG1.Field20 = 'EMPLOYMENT STATUS'
			AND DG1.Field21 = 'SCHEDULED_HOURS'
			AND DG1.Field22 = 'EARNINGS_EFFECTIVE_DATE'
			AND DG1.Field23 = 'Accomodates Restrictions'
			AND DG1.Field24 = 'DATE_HIRED'
			AND DG1.Field25 = 'Employee Home EMail'
			AND DG1.Field26 = 'WORK_EMAIL'
			AND DG1.Field27 = 'Employee Type')
		GOTO CONTINUEPROCESSING
	Else
		If Not exists (Select top 1 * 
			from DataIOGeneric DG2
			WHERE DG2.mapJobID = @intJobID
				AND (DG2.Field1 = 'Customer Number'
				OR DG2.Field2 = 'Employee ID'
				OR DG2.Field3 = 'SSN'
				OR DG2.Field4 = 'FIRST NAME'
				OR DG2.Field5 = 'MIDDLE NAME'
				OR DG2.Field6 = 'LAST NAME'
				OR DG2.Field7 = 'ADDRESS_LN1'
				OR DG2.Field8 = 'ADDRESS_LN2'
				OR DG2.Field9 = 'CITY_NM'
				OR DG2.Field10 = 'STATE_CD'
				OR DG2.Field11 = 'ZIP_CD'
				OR DG2.Field12 = 'COUNTRY_CD'
				OR DG2.Field13 = 'Personnel Areakey'
				OR DG2.Field14 = 'DATE_OF_BIRTH'
				OR DG2.Field15 = 'GENDER'
				OR DG2.Field16 = 'Marital Status'
				OR DG2.Field17 = 'Occupation'
				OR DG2.Field18 = 'ADJUSTED_SERVICE'
				OR DG2.Field19 = 'TERMINATED_DATE'
				OR DG2.Field20 = 'EMPLOYMENT STATUS'
				OR DG2.Field21 = 'SCHEDULED_HOURS'
				OR DG2.Field22 = 'EARNINGS_EFFECTIVE_DATE'
				OR DG2.Field23 = 'Accomodates Restrictions'
				OR DG2.Field24 = 'DATE_HIRED'
				OR DG2.Field25 = 'Employee Home EMail'
				OR DG2.Field26 = 'WORK_EMAIL'
				OR DG2.Field27 = 'Employee Type'))
		SET @intError = 1
		Set @varLogMsg = @varLogMsg + ' - No Header record found'
		GOTO ERRORHANDLER;
		
		Begin
		Select top 1 @varFld1 = DG3.Field1, @varFld2 = DG3.Field2, @varFld3 = DG3.Field3
		---,		DG2.Field1, DG2.Field2, DG2.Field3, DG2.Field4, DG2.Field5, DG2.Field6, DG2.Field7,
		---	DG2.Field8, DG2.Field9, DG2.Field10, DG2.Field11, DG2.Field12, DG2.Field13, DG2.Field14,
		---	DG2.Field15, DG2.Field16, DG2.Field17, DG2.Field18, DG2.Field19, DG2.Field21, DG2.Field22,
		---	DG2.Field23, DG2.Field24, DG2.Field25, DG2.Field26, DG2.Field27
		from DataIOGeneric DG3
			WHERE DG3.mapJobID = @intJobID
			AND (DG3.Field1 = 'Customer Number'
				OR DG3.Field2 = 'Employee ID'
				OR DG3.Field3 = 'SSN'
				OR DG3.Field4 = 'FIRST NAME'
				OR DG3.Field5 = 'MIDDLE NAME'
				OR DG3.Field6 = 'LAST NAME'
				OR DG3.Field7 = 'ADDRESS_LN1'
				OR DG3.Field8 = 'ADDRESS_LN2'
				OR DG3.Field9 = 'CITY_NM'
				OR DG3.Field10 = 'STATE_CD'
				OR DG3.Field11 = 'ZIP_CD'
				OR DG3.Field12 = 'COUNTRY_CD'
				OR DG3.Field13 = 'Personnel Areakey'
				OR DG3.Field14 = 'DATE_OF_BIRTH'
				OR DG3.Field15 = 'GENDER'
				OR DG3.Field16 = 'Marital Status'
				OR DG3.Field17 = 'Occupation'
				OR DG3.Field18 = 'ADJUSTED_SERVICE'
				OR DG3.Field19 = 'TERMINATED_DATE'
				OR DG3.Field20 = 'EMPLOYMENT STATUS'
				OR DG3.Field21 = 'SCHEDULED_HOURS'
				OR DG3.Field22 = 'EARNINGS_EFFECTIVE_DATE'
				OR DG3.Field23 = 'Accomodates Restrictions'
				OR DG3.Field24 = 'DATE_HIRED'
				OR DG3.Field25 = 'Employee Home EMail'
				OR DG3.Field26 = 'WORK_EMAIL'
				OR DG3.Field27 = 'Employee Type')
		SET @intError = 1
		Set @varLogMsg = @varLogMsg + ' - Header Contains ' + @varFld1 + ' ' + @VarFld2 + ' ' + @varFld3
		GOTO ERRORHANDLER
		END;
			***/	
					
	--- CONTINUEPROCESSING:
	/******************************************************************          
	  Update Demo when a match is found on DatIOGeneric.
	******************************************************************/          
	SET @varLogMsg = 'Update Demo'          
	          
	UPDATE Demo
		Set EmployeeFirstName = Left(Generic.Field5,50),
			EmployeeMiddleName = Left(Generic.Field6,50),
			EmployeeLastName = Left(Generic.Field7,50),
			StreetAddress1 = Left(Generic.Field8,50),
			StreetAddress2 = Left(Generic.Field9,50),
			StreetAddress3 = Left(Generic.Field10,50),
			City = Left(Generic.Field11,50),
			ResidenceStateProvince = Left(Generic.Field12,25),
			PostalCode = Left(Generic.Field13,15),
			CountryCode = Left(Generic.Field14,50),
			WorkStateProvince = Left(Generic.Field15,25),
			DateofBirth = Generic.Field16,
			Gender = Left(Generic.Field17,25),
			MaritalStatus = Left(Generic.Field18,25),
			Occupation = Left(Generic.Field19,100),
			HireDate = ISNUll(Generic.Field20, Generic.Field25),
			EmploymentTerminationDate = Generic.Field21,
			EmploymentStatus = Left(Generic.Field22,25),
			WeeklyScheduledWorkHours = Left(Generic.Field23,25),
			DateofLastSalaryChange = Generic.Field24,
			AccommodatesRestrictions = 'Y',
			SickPayHours = '000000',
			EmployeeTaxpayerID = Left(Generic.Field4,25),
			OriginalHireDate = Generic.Field25
	FROM DataIOTCSDemo Demo
		Inner Join DataIOGeneric Generic
			On Generic.mapJobID = Demo.mapJobID
				AND Demo.EmployeeID = Generic.Field3
	WHERE Demo.mapJobID = @intJobID
		AND Demo.mapDirectionFlag = 0
		AND Demo.EmployeeID = Generic.Field3
		AND Generic.Field1 <> 'Customer_Number'
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	
	IF @@ERROR != 0                       
	 BEGIN                      
	  SET @intError = 1                      
	  GOTO ERRORHANDLER                      
	 END   
	
	/******************************************************************
	  Create Demo when no match found
	*******************************************************************/
	
	Set @varLogMsg = 'Create Demo'
	
	Insert Into DataIOTCSDemo (
		mapDataChangeDate,
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		RecordType,
		CustomerNumber,
		EmployeeID,
		EmployeeIDType,
		EmployeeFirstName,
		EmployeeMiddleName,
		EmployeeLastName,
		StreetAddress1,
		StreetAddress2,
		StreetAddress3,
		City,
		ResidenceStateProvince,
		PostalCode,
		CountryCode,
		WorkStateProvince,
		DateofBirth,
		Gender,
		MaritalStatus,
		Occupation,
		HireDate,
		EmploymentTerminationDate,
		EmploymentStatus,
		WeeklyScheduledWorkHours,
		DateofLastSalaryChange,
		AccommodatesRestrictions,
		SickPayHours,
		EmployeeTaxpayerID,
		OriginalHireDate
		)
	Select Distinct
		GetDate (),
		@intJobID,
		@intJobRunLogID,
		0,
		@intSystemID,
		@intClientID,
		'02',
		Generic0.Field1,					-- CustomerNumber
		Generic0.Field3,					-- EmployeeID
		'EEID',							-- EEID Type
		Left(Generic0.Field5,50),				-- First Name
		Left(Generic0.Field6,50),				-- Middle Name
		Left(Generic0.Field7,50),				-- Last Name
		Left(Generic0.Field8,50),				-- ADDR1
		Left(Generic0.Field9,50),				-- ADDR2
		Left(Generic0.Field10,50),				-- ADDR3
		Left(Generic0.Field11,50),				-- City
		Left(Generic0.Field12,25),				-- State 
		Left(Generic0.Field13,15),				-- Postal Code
		Left(Generic0.Field14,50),				-- Country Code
		Left(Generic0.Field15,25),				-- Work State
		Generic0.Field16,					-- DOB
		Left(Generic0.Field17,25),				-- Gender
		Left(Generic0.Field18,25),				-- Marital Status
		Left(Generic0.Field19,100),				-- Occupation
		ISNUll(Generic0.Field20, Generic0.Field25),		-- Hire Date
		Generic0.Field21,					-- Term Date
		Left(Generic0.Field22,25),				-- Status
		Left(Generic0.Field23,25),				-- Weekly Sch Work Hours
		Generic0.Field24,					-- Date of Last Salalry Chg
		'Y',							-- Accomodates Restrictionsw
		'000000',						-- Sick Pay Hours
		Left(Generic0.Field4,25),				-- SSN
		Generic0.Field25					-- Original Hire Date
	From DataIOGeneric Generic0
	WHERE Generic0.mapJobID = @intJobID
		AND Generic0.Field1 <> 'Customer_Number'
		AND NOT EXISTS (Select *  from DataIOTCSDemo Demo0
					Where Generic0.mapJobID = Demo0.mapJobID
						AND Demo0.EmployeeID = Generic0.Field3)
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	
	IF @@ERROR != 0                       
	 BEGIN                      
	  SET @intError = 1                      
	  GOTO ERRORHANDLER                      
	 END   
	
	/******************************************************************
	Create FMLA1 record for all rows in DataIOGeneric
	*******************************************************************/
	
	Set @varLogMsg = 'Create FMLA1 - for EEs in DataIOGeneric'

	Insert Into DataIOTCSFMLA1 (
		mapDataChangeDate,
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		RecordType,
		CustomerNumber,
		EmployeeID,
		EmployeeHomePhone,
		EmployeeWorkPhone,
		EmployeeWorkPhoneExtension,
		EmployeeHomeEmail,
		EmployeeWorkEmail,
		EmployeeWorkMailStreetAddress1,
		EmployeeWorkMailStreetAddress2)
	Select Distinct
		GetDate (),
		@intJobID,
		@intJobRunLogID,
		0,
		@intSystemID,
		@intClientID,
		'05',
		Generic1.Field1,					-- CustomerNumber
		Generic1.Field3,					-- EmployeeID
		ISNULL(Left(Generic1.Field26,15),'9999999999'),		-- EmployeeHomePhone
		ISNULL(Left(Generic1.Field27,15),'9999999999'),		-- EmployeeWorkPhone
		Left(Generic1.Field28,15),				-- EmployeeWorkPhoneExtension
		Left(Generic1.Field29,150),				-- EmployeeHomeEmail
		Left(Generic1.Field30,150),				-- EmployeeWorkEmail
		Left(Generic1.Field31,50),				-- EmployeeWorkMailStreetAddress1
		Left(Generic1.Field32,50)				-- EmployeeWorkMailStreetAddress2
	From DataIOGeneric Generic1
	WHERE Generic1.mapJobID = @intJobID
		AND Generic1.Field1 <> 'Customer_Number'
				
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	
	IF @@ERROR != 0                       
	 BEGIN                      
	  SET @intError = 1                      
	  GOTO ERRORHANDLER                      
	 END   

	/******************************************************************
	Create FMLA2 record for all rows in DataIOGeneric
	*******************************************************************/
		
	Set @varLogMsg = 'Create FMLA2 - for EEs in DataIOGeneric'
	
	Insert Into DataIOTCSFMLA2 (
		mapDataChangeDate,
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		RecordType,
		CustomerNumber,
		EmployeeID,
		EmployeeWorkMailStreetAddress3,
		EmployeeWorkCity,
		EmployeeWorkPostalCode,
		ManagerFirstName,
		ManagerMiddleName,
		ManagerLastName,
		ManagerEmail,
		ManagerPhone,
		HoursWorkedInPast12Months,
		SalaryorHourlyWageIndicator,
		WorkOnSunday,
		WorkOnMonday,
		WorkOnTuesday,
		WorkOnWednesday,
		WorkOnThursday,
		WorkOnFriday,
		WorkOnSaturday,
		DoDaysOffChangeDuringLeave,
		EmployeeJobTitle,
		OfficeName,
		ReportingGroup,
		KeyEmployee)
	Select Distinct
		GetDate (),
		@intJobID,
		@intJobRunLogID,
		0,
		@intSystemID,
		@intClientID,
		'06',
		Generic2.Field1,				-- CustomerNumber
		Generic2.Field3,				-- EmployeeID
		Left(Generic2.Field32,50),			-- EmployeeWorkMailStreetAddress3
		Left(Generic2.Field34,50),			-- EmployeeWorkCity
		RIGHT('00000'+ISNULL(Generic2.Field35,''),5),	-- EmployeeWorkPostalCode
		Left(Generic2.Field36,50),			-- ManagerFirstName
		Left(Generic2.Field37,50),			-- ManagerMiddleName
		Left(Generic2.Field38,50),			-- ManagerLastName
		Left(Generic2.Field39,150),			-- ManagerEmail
		ISNULL(Generic2.Field40,'9999999999'),		-- ManagerPhone
		'125000',					-- HoursWorkedInPast12Months
		Left(Generic2.Field41,10),				-- SalaryorHourlyWageIndicator
		'N',						-- WorkOnSunday
		'N',						-- WorkOnMonday
		'N',						-- WorkOnTuesday
		'N',						-- WorkOnWednesday
		'N',						-- WorkOnThursday
		'N',						-- WorkOnFriday
		'N',						-- WorkOnSaturday
		'Y',						-- DoDaysOffChangeDuringLeave
		Left(Generic2.Field19,80),			-- EmployeeJobTitle
		'Endurance Services ',				-- OfficeName
		'000001',					-- ReportingGroup
		' '						-- KeyEmployee
	From DataIOGeneric Generic2
		WHERE Generic2.mapJobID = @intJobID
		AND Generic2.Field1 <> 'Customer_Number'
				
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	IF @@ERROR != 0                       
	 BEGIN                      
	  SET @intError = 1                      
	  GOTO ERRORHANDLER                      
	 END   
--Begin TASK0241714
    /******************************************************************
		Insert Coverage Rows for Product 0469 from product 0008
	******************************************************************/          
		SET @varLogMsg = 'Insert Coverage Records for product 0469'          
		 
		 		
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
		 		Cov.CustomerNumber,
		 		Cov.EmployeeID,						-- EmployeeID
		 		'0469'	,							-- Product
		 		'00951615',							-- Policy,
		 		'0001',								-- Division
		 		'001',								-- PolicyEligibilityGroupClass,
		 		'01',								-- Choice,
		 		cov.EffectiveDateofEmployeeCoverage,   --effectivedateofemployeecoverage                   
     			cov.CoverageTerminationDate,		-- TerminationDateofEmployeeCoverage,
	      		'00000000', 						-- Earnings,
		 		'WK', 								-- EarningsPeriod,
		 		'000000'							-- EmployeePostTaxContribution
		 	From DataIOTCSCoverage Cov
		 		Where Cov.mapJOBID = @IntJobId 
		 		  and Cov.mapDirectionFlag = 1
		 		  and Cov.Product = '0008'
		
		 		  
		 	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		 	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
--End TASK0241714
	
	/******************************************************************
	Update Trailer Counts
	*******************************************************************/
	SET @varLogMsg = 'Update Trailer Counts'                                                                       
	                                                                      
	EXEC sp_TCS_DataIO_Update_TrailerCounts @intClientID, @intJobID, @intJobRunLogID                                              
	                                               
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg            
	
	IF @@ERROR != 0                       
	 BEGIN                      
	  SET @intError = 1                      
	  GOTO ERRORHANDLER                      
	 END 
	Return
	
	/******************************************************************                                                                      
	  Error Handler                                                                      
	*******************************************************************/                               
	ERRORHANDLER:                    
	  --Get the SP Name from the SysObjects Table                  
	 SELECT @varSPName = Name                  
	 FROM SysObjects                  
	 WHERE ID = @@PROCID                  
           
	 -- Store the Error Message in the var                  
	 SELECT @varMessage =                   
	  CASE @intError                  
	   WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'                  
	   ELSE 'General Error at ' + Cast(@intError as varchar)                  
	  END                  
	  
	--This will Raise the Error with the SP Name :: Error Message Set Above
	Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	/*************************************************************************
	Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0
	RaisError (@varMessage, 16, 1)

	RETURN
	Go

Exec dba.stagetodbo
Go