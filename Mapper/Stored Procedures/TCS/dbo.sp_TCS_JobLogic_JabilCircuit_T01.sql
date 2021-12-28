Create Procedure stage.sp_TCS_JobLogic_JabilCircuit_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for JabilCircuit

	Inputs : ClientID
	JobID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Jay Buckley September 8, 2015 QC#203687

	History : 
			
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
	
	Set @varStoredProc = 'sp_TCS_JobLogic_JabilCircuit_T01'

	Begin Try
	
	/******************************************************************          
	  Update Demo when a match is found on DatIOGeneric.
	******************************************************************/          
	SET @varLogMsg = 'Update Demo - DateofLastSalarayChange'          
	          
	UPDATE Demo
		Set EmployeeFirstName = Generic.Field4,
			EmployeeMiddleName = Generic.Field5,
			EmployeeLastName = Generic.Field6,
			StreetAddress1 = Generic.Field7,
			StreetAddress2 = Generic.Field8,
			StreetAddress3 = '                                        ',
			City = Generic.Field9,
			ResidenceStateProvince = Generic.Field10,
			PostalCode = RIGHT('00000'+ISNULL(Generic.Field11,''),5),
			CountryCode = Generic.Field12,
			WorkStateProvince = DCJC.Field3,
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
	WHERE Demo.mapJobID = @intJobID
		AND Demo.mapDirectionFlag = 0
	---	AND Demo.EmployeeID = Generic.Field2 this was the EEID is no longer being populated
		AND Demo.EmployeeID = Generic.Field3
		AND Generic.Field1 <> 'CUSTOMER NUMBER'
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	
	/******************************************************************
	  Create Demo when no match found
	*******************************************************************/
	
	Set @varLogMsg = 'Create FMLA1 - for EEs in DataIOGeneric'
	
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
		Generic0.Field7,
		Generic0.Field8,
		'                                        ',
		Generic0.Field9,
		Generic0.Field10,
		RIGHT('00000'+ISNULL(Generic0.Field11,''),5),
		Generic0.Field12,
		ISNULL(DCJC0.Field3,'FL'),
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
		ISNUll(DCJC2.Field2, '099999'),			-- ReportingGroup
		' '						-- KeyEmployee
	From DataIOGeneric Generic2
		LEFT OUTER JOIN mapJobDataConfig DCJC2
			On Generic2.mapJobID = DCJC2.mapJobID
				AND DCJC2.ActiveConfiguration = 1
				And DCJC2.Field1 = Generic2.Field13
	WHERE Generic2.mapJobID = @intJobID
		AND Generic2.Field1 <> 'CUSTOMER NUMBER'
		AND Generic2.mapDirectionFlag = 1
		AND Generic2.Field13 <> 'Juarez Nypro'
		
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/******************************************************************
	Update Trailer Counts
	*******************************************************************/
	SET @varLogMsg = 'Update Trailer Counts'                                                                       
	                                                                      
	EXEC sp_TCS_DataIO_Update_TrailerCounts @intClientID, @intJobID, @intJobRunLogID                                              
	                                               
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg            
	
	End Try
	
	Begin Catch
	
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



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
