Create Procedure stage.sp_TCS_JobLogic_JabilCircuit_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for JabilCircuit

	Inputs : ClientID
	JobID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Jay Buckley September 8, 2015 QC#203687

	History : Jay Buckley February 11, 2019 TASK0317641
				Additional filed added to FMLA file for Mapping.
				Jay 2/14/2019 with same request as above, replace | with - in Address1 & 2 to allow census to run correctly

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
	
	Set @varStoredProc = 'sp_TCS_JobLogic_JabilCircuit_T01'

		/******************************************************************          
	  Check to make sure Input file received is in correct format
	  If not generate error and email CR&A
	******************************************************************/     

/* This coding is not yest working Jay 2/11/2019	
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
				
					
	CONTINUEPROCESSING: */
	/******************************************************************          
	  Update Demo when a match is found on DatIOGeneric.
	******************************************************************/          
	SET @varLogMsg = 'Update Demo - DateofLastSalarayChange'          
	          
	UPDATE Demo
		Set EmployeeFirstName = Generic.Field4,
			EmployeeMiddleName = Generic.Field5,
			EmployeeLastName = Generic.Field6,
			---StreetAddress1 = Generic.Field7,		2/14/19 Jay client is sending | in address which causes issue in Census templates
			StreetAddress1 = REPLACE(Generic.Field7,'|','-'),
			---StreetAddress2 = Generic.Field8,
			StreetAddress2 = REPLACE(Generic.Field8,'|','-'),
			StreetAddress3 = '                                        ',
			City = Generic.Field9,
			ResidenceStateProvince = Generic.Field10,
			PostalCode = RIGHT('00000'+ISNULL(Generic.Field11,''),5),
			CountryCode = Generic.Field12,
			---WorkStateProvince = DCJC.Field3, --- Jay 2/11/19 old field
			WorkStateProvince =					--- Jay 2/12/19 added
				CASE
					When DCJC.Field4 = 'ResState' THEN Generic.Field10
					ELSE DCJC.Field4
				END,
			DateofBirth = Generic.Field14,
			Gender = Generic.Field15,
			MaritalStatus = Generic.Field16,
			Occupation = Generic.Field17,
			HireDate = ISNUll(Generic.Field18, Generic.Field24),
			EmploymentTerminationDate = Generic.Field19,
			EmploymentStatus = Generic.Field20,
			WeeklyScheduledWorkHours = Generic.Field21,
			DateofLastSalaryChange = Generic.Field22,
			AccommodatesRestrictions = Generic.Field23,
			SickPayHours = '000000',
			EmployeeTaxpayerID = Generic.Field3,
			OriginalHireDate = Generic.Field24
	FROM DataIOTCSDemo Demo
		Inner Join DataIOGeneric Generic
			On Generic.mapJobID = Demo.mapJobID
			---	AND Demo.EmployeeID = Generic.Field2 this was the EEID is no longer being populated
				AND Demo.EmployeeID = Generic.Field3
		INNER JOIN mapJobDataConfig DCJC
			On Generic.mapJobID = DCJC.mapJobID
				AND DCJC.ActiveConfiguration = 1
				And DCJC.Field1 = Generic.Field13
				AND DCJC.Field2 = Generic.Field28	--- Jay 2/11/19 added
	WHERE Demo.mapJobID = @intJobID
		AND Demo.mapDirectionFlag = 0
	---	AND Demo.EmployeeID = Generic.Field2 this was the EEID is no longer being populated
		AND Demo.EmployeeID = Generic.Field3
		AND Generic.Field1 <> 'CUSTOMER NUMBER'
	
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
	
	Set @varLogMsg = 'Create Demo - for EEs in DataIOGeneric'
	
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
		---Generic0.Field2, 	this was the EEID is no longer being populated				-- EmployeeID
		Generic0.Field3,					-- EmployeeID
		'SSN',
		Generic0.Field4,
		Generic0.Field5,
		Generic0.Field6,
		---Generic0.Field7,	2/14/19 Jay client is sending | in address which causes issue in Census templates
		REPLACE(Generic0.Field7,'|','-'),
		---Generic0.Field8,
		REPLACE(Generic0.Field8,'|','-'),
		'                                        ',
		Generic0.Field9,
		Generic0.Field10,
		RIGHT('00000'+ISNULL(Generic0.Field11,''),5),
		Generic0.Field12,
		---ISNULL(DCJC0.Field3,'FL'),--- Jay 2/11/19 old field
		CASE					--- Jay 2/12/19 added
					When DCJC0.Field4 = 'ResState' THEN Generic0.Field10
					ELSE DCJC0.Field4
		END,
		Generic0.Field14,
		Generic0.Field15,
		Generic0.Field16,
		Generic0.Field17,
		ISNUll(Generic0.Field18, Generic0.Field24),
		Generic0.Field19,
		Generic0.Field20,
		Generic0.Field21,
		Generic0.Field22,
		Generic0.Field23,
		'000000',
		Generic0.Field3,
		Generic0.Field24
	From DataIOGeneric Generic0
	LEFT OUTER JOIN mapJobDataConfig DCJC0
		On Generic0.mapJobID = DCJC0.mapJobID
			AND DCJC0.ActiveConfiguration = 1
			And DCJC0.Field1 = Generic0.Field13
			And DCJC0.Field2 = Generic0.Field28		--- Jay 2/11/19 added
	WHERE Generic0.mapJobID = @intJobID
		AND Generic0.Field1 <> 'CUSTOMER NUMBER'
		AND Generic0.mapDirectionFlag = 1
		AND Generic0.Field13 <> 'Juarez Nypro'
		AND NOT EXISTS (Select *  from DataIOTCSDemo Demo0
				Where Generic0.mapJobID = Demo0.mapJobID
				---AND Demo0.EmployeeID = Generic0.Field2) this was the EEID is no longer being populated
				AND Demo0.EmployeeID = Generic0.Field3)
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	
	IF @@ERROR != 0                       
	 BEGIN                      
	  SET @intError = 1                      
	  GOTO ERRORHANDLER                      
	 END   
	
	--- Section added 2/12/19 Jay
	/******************************************************************          
	  Update Coverage		
	******************************************************************/          
	SET @varLogMsg = 'Update Coverage - Division'          
	          
	UPDATE COV
		Set COV.Division = RIGHT(DCJC3.Field3,4)
	FROM DataIOTCSCoverage COV
		Inner Join DataIOGeneric Generic3
			On Generic3.mapJobID = COV.mapJobID
				AND COV.EmployeeID = Generic3.Field3
		INNER JOIN mapJobDataConfig DCJC3
			On Generic3.mapJobID = DCJC3.mapJobID
				AND DCJC3.ActiveConfiguration = 1
				And DCJC3.Field1 = Generic3.Field13
				And DCJC3.Field2 = Generic3.Field28
	WHERE COV.mapJobID = @intJobID
		AND COV.mapDirectionFlag = 0
		AND COV.EmployeeID = Generic3.Field3
		AND Generic3.Field1 <> 'CUSTOMER NUMBER'
		
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	
	IF @@ERROR != 0                       
	 BEGIN                      
	  SET @intError = 1                      
	  GOTO ERRORHANDLER                      
	 END   
	--- End added 2/12/19 section
	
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
		---Generic1.Field2, 	this was the EEID is no longer being populated	
		Generic1.Field3,					-- EmployeeID
		'9999999999',						-- EmployeeHomePhone
		'9999999999',						-- EmployeeWorkPhone
		'     ',						-- EmployeeWorkPhoneExtension
		Generic1.Field25,					-- EmployeeHomeEmail
		Generic1.Field26,					-- EmployeeWorkEmail
		'                                        ',		-- EmployeeWorkMailStreetAddress1
		'                                        '		-- EmployeeWorkMailStreetAddress2
	From DataIOGeneric Generic1
	WHERE Generic1.mapJobID = @intJobID
		AND Generic1.Field1 <> 'CUSTOMER NUMBER'
		AND Generic1.mapDirectionFlag = 1
		AND Generic1.Field13 <> 'Juarez Nypro'
		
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
		---Generic2.Field2, this was the EEID is no longer being populated
		Generic2.Field3,				-- EmployeeID
		'                                        ',	-- EmployeeWorkMailStreetAddress3
		'          ',					-- EmployeeWorkCity
		'           ',					-- EmployeeWorkPostalCode
		'               ',				-- ManagerFirstName
		'               ',				-- ManagerMiddleName
		'                         ',			-- ManagerLastName
		'                         ',			-- ManagerEmail
		'          ',					-- ManagerPhone
		'125000',					-- HoursWorkedInPast12Months
		Generic2.Field27,				-- SalaryorHourlyWageIndicator
		'N',						-- WorkOnSunday
		'N',						-- WorkOnMonday
		'N',						-- WorkOnTuesday
		'N',						-- WorkOnWednesday
		'N',						-- WorkOnThursday
		'N',						-- WorkOnFriday
		'N',						-- WorkOnSaturday
		'Y',						-- DoDaysOffChangeDuringLeave
		Generic2.Field17,				-- EmployeeJobTitle
		'Jabil Circuit Inc.',				-- OfficeName
		---ISNUll(DCJC2.Field2, '099999'),			-- ReportingGroup		Jay 2/11/19 old code
		ISNUll(DCJC2.Field3, '099999'),			-- ReportingGroup
		' '						-- KeyEmployee
	From DataIOGeneric Generic2
		LEFT OUTER JOIN mapJobDataConfig DCJC2
			On Generic2.mapJobID = DCJC2.mapJobID
				AND DCJC2.ActiveConfiguration = 1
				And DCJC2.Field1 = Generic2.Field13
				and DCJC2.Field2 = Generic2.Field28		--- Jay 2/11/19 added
	WHERE Generic2.mapJobID = @intJobID
		AND Generic2.Field1 <> 'CUSTOMER NUMBER'
		AND Generic2.mapDirectionFlag = 1
		AND Generic2.Field13 <> 'Juarez Nypro'
		
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	IF @@ERROR != 0                       
	 BEGIN                      
	  SET @intError = 1                      
	  GOTO ERRORHANDLER                      
	 END   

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