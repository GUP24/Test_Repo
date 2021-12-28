Create Procedure stage.sp_TCS_JobLogic_Petco_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for Petco

	Inputs : ClientID
	JobID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Sean Macklin 23-June-2014 QC#193554

	History : 
	
		Jeremy Gannaway	08/22/2014	QC# 193554
		-Modified Earnings Mapping
		
		Sean Macklin 15-Jan-2015 QC#193554
		-Mapping update
		
		Jay Buckley 02/25/2016
		-Modified to use LIKE in determining coverage records to create.
		THis is to avoid change made by Mercer changing the year on the 
		plan decsrption (Field19)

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

	SET @intClientID = 20019
	SET @intJobID = 1449
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/

	Set @varStoredProc = 'sp_TCS_JobLogic_Petco_T01'

	Begin Try

		/******************************************************************
		Category Manager Level = CEO or EVP or SVP/CO or VP and Benefit Product Display Name = 2015 Basic Short-term Disability
			Product Code = 0031
			Policy # = 00415552
			Division = 0001
			PEG = 001
			Choice  = 01
			EE Contrib % = 000000
		*******************************************************************/
		Set @varLogMsg = 'Category Manager Level = CEO or EVP or SVP/CO or VP and Benefit Product Display Name = 2015 Basic Short-term Disability'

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
			'330949960',
			D.Field1,												-- EmployeeID
			'0031',													-- Product,
			'00415552',												-- Policy,
			'0001',													-- Division,
			'001',													-- PolicyEligibilityGroupClass,
			'01',													-- Choice,
			Convert (VarChar,Cast (D.Field22 As DateTime),101),		-- EffectiveDateofEmployeeCoverage,
			Convert (VarChar,Cast (D.Field23 As DateTime),101),		-- CoverageTerminationDate,
			Case
				When Field27 = 'H'  And D.Field24 < 5000.00 Then Replace(Str(Replace(Convert(Decimal(10,2), Convert(Money, IsNull(D.Field24,'0'))*40),'.',''),8), ' ', '0')
				Else Replace(Str(Replace(Convert(Decimal(10,2), Convert(Money, IsNull(D.Field24,'0'))/52),'.',''),8), ' ', '0')
			End,													-- Earnings,
			'WK ',													-- EarningsPeriod,
			'000000'												-- EmployeePostTaxContribution
		From DataIOGeneric D
		Where MapJobID = @intJobID
			And mapErrorCode Is Null
			And Field26 In ('CEO','EVP','SVP/CO','VP')
		---	And Field19 = '2015 Basic Short-term Disability' 						---Jay 2/25/16
			And Field19 like '%Basic Short-term Disability%'						---Jay 2/25/16
			
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Category Manager Level = CEO or EVP or SVP/CO or VP and Benefit Product Display Name = 2015 Basic Long-term Disability
			Product code = 0038
			Policy # = 00415552
			Division = 0001
			PEG = 001
			Choice  = 01
			Contrib % = 000000
		*******************************************************************/
		Set @varLogMsg = 'Category Manager Level = CEO or EVP or SVP/CO or VP and Benefit Product Display Name = 2015 Basic Long-term Disability'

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
			'330949960',
			D.Field1,												-- EmployeeID
			'0038',													-- Product,
			'00415552',												-- Policy,
			'0001',													-- Division,
			'001',													-- PolicyEligibilityGroupClass,
			'01',													-- Choice,
			Convert (VarChar,Cast (D.Field22 As DateTime),101),		-- EffectiveDateofEmployeeCoverage,
			Convert (VarChar,Cast (D.Field23 As DateTime),101),		-- CoverageTerminationDate,
			Case 
				When Field27 = 'H'  And D.Field24 < 5000.00 Then Replace(Str(Replace(Convert(Decimal(10,2), Convert(Money, IsNull(D.Field24,'0'))*40*52/12),'.',''),8), ' ', '0')
				Else Replace(Str(Replace(Convert(Decimal(10,2), Convert(Money, IsNull(D.Field24,'0'))/12),'.',''),8), ' ', '0')
			End,													-- Earnings,
			'MO ',													-- EarningsPeriod,
			'000000'												-- EmployeePostTaxContribution
		From DataIOGeneric D
		Where MapJobID = @intJobID
			And mapErrorCode Is Null
			And Field26 In ('CEO','EVP','SVP/CO','VP')
			---And Field19 = '2015 Basic Long-term Disability'						---Jay 2/25/16
			And Field19 like '%Basic Long-term Disability%'							---Jay 2/25/16

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Category Manager Level = Director and Benefit Product Display Name = 2015 Basic Short-term Disability
			Product Code = 0031
			Policy# = 00415552 
			Division 0001
			PEG = 002
			Choice = 01
			Contrib % = 000000
		*******************************************************************/
		Set @varLogMsg = 'Category Manager Level = Director and Benefit Product Display Name = 2015 Basic Short-term Disability'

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
			'330949960',
			D.Field1,												-- EmployeeID
			'0031',													-- Product,
			'00415552',												-- Policy,
			'0001',													-- Division,
			'002',													-- PolicyEligibilityGroupClass,
			'01',													-- Choice,
			Convert (VarChar,Cast (D.Field22 As DateTime),101),		-- EffectiveDateofEmployeeCoverage,
			Convert (VarChar,Cast (D.Field23 As DateTime),101),		-- CoverageTerminationDate,
			Case
				When Field27 = 'H'  And D.Field24 < 5000.00 Then Replace(Str(Replace(Convert(Decimal(10,2), Convert(Money, IsNull(D.Field24,'0'))*40),'.',''),8), ' ', '0')
				Else Replace(Str(Replace(Convert(Decimal(10,2), Convert(Money, IsNull(D.Field24,'0'))/52),'.',''),8), ' ', '0')
			End,													-- Earnings,
			'WK ',													-- EarningsPeriod,
			'000000'												-- EmployeePostTaxContribution
		From DataIOGeneric D
		Where MapJobID = @intJobID
			And mapErrorCode Is Null
			And Field26 In ('Director')
			---And Field19 = '2015 Basic Short-term Disability'					---Jay 2/25/16
			And Field19 like '%Basic Short-term Disability%'					---Jay 2/25/16

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Category Manager Level = Director and Benefit Product Display Name = 2015 Basic Long-term Disability
			Product Code = 0038
			Policy# = 00415552
			Division 0001
			PEG = 002
			Choice = 01
			Contrib % = 000000
		*******************************************************************/
		Set @varLogMsg = 'Category Manager Level = Director and Benefit Product Display Name = 2015 Basic Long-term Disability'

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
			'330949960',
			D.Field1,												-- EmployeeID
			'0038',													-- Product,
			'00415552',												-- Policy,
			'0001',													-- Division,
			'002',													-- PolicyEligibilityGroupClass,
			'01',													-- Choice,
			Convert (VarChar,Cast (D.Field22 As DateTime),101),		-- EffectiveDateofEmployeeCoverage,
			Convert (VarChar,Cast (D.Field23 As DateTime),101),		-- CoverageTerminationDate,
			Case 
				When Field27 = 'H'  And D.Field24 < 5000.00 Then Replace(Str(Replace(Convert(Decimal(10,2), Convert(Money, IsNull(D.Field24,'0'))*40*52/12),'.',''),8), ' ', '0')
				Else Replace(Str(Replace(Convert(Decimal(10,2), Convert(Money, IsNull(D.Field24,'0'))/12),'.',''),8), ' ', '0')
			End,													-- Earnings,
			'MO ',													-- EarningsPeriod,
			'000000'												-- EmployeePostTaxContribution
		From DataIOGeneric D
		Where MapJobID = @intJobID
			And mapErrorCode Is Null
			And Field26 In ('Director')
			---And Field19 = '2015 Basic Long-term Disability'					---Jay 2/25/16
			And Field19 like '%Basic Long-term Disability%'						---Jay 2/25/16

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Category Employee Type = H and Benefit Product Display Name = 2015 Basic Short-term Disability
			Product Code = 0031
			Policy# = 00415552
			Division 0001
			PEG = 004
			Choice = 01
			Contrib % = 000000
		*******************************************************************/
		Set @varLogMsg = 'Category Employee Type = H and Benefit Product Display Name = 2015 Basic Short-term Disability'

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
			'330949960',
			D.Field1,												-- EmployeeID
			'0031',													-- Product,
			'00415552',												-- Policy,
			'0001',													-- Division,
			'004',													-- PolicyEligibilityGroupClass,
			'01',													-- Choice,
			Convert (VarChar,Cast (D.Field22 As DateTime),101),		-- EffectiveDateofEmployeeCoverage,
			Convert (VarChar,Cast (D.Field23 As DateTime),101),		-- CoverageTerminationDate,
			Case
				When Field27 = 'H'  And D.Field24 < 5000.00 Then Replace(Str(Replace(Convert(Decimal(10,2), Convert(Money, IsNull(D.Field24,'0'))*40),'.',''),8), ' ', '0')
				Else Replace(Str(Replace(Convert(Decimal(10,2), Convert(Money, IsNull(D.Field24,'0'))/52),'.',''),8), ' ', '0')
			End,													-- Earnings,
			'WK ',													-- EarningsPeriod,
			'000000'												-- EmployeePostTaxContribution
		From DataIOGeneric D
		Where MapJobID = @intJobID
			And mapErrorCode Is Null
			And Field27 = 'H'
			---And Field19 = '2015 Basic Short-term Disability'						---Jay 2/25/16
			And Field19 like '%Basic Short-term Disability%'						---Jay 2/25/16
			And Not Exists (Select * From DataIOTCSCoverage D2 Where D2.mapJobID = D.mapJobID And D2.EmployeeID = D.Field1 And D2.Product = '0031')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Category Employee Type = H and Benefit Product Display Name = 2015 Basic Long-term Disability
			Product Code = 0038
			Policy# = 00415552
			Division 0001
			PEG = 004
			Choice = 01
			Contrib % = 000000
		*******************************************************************/
		Set @varLogMsg = 'Category Employee Type = H and Benefit Product Display Name = 2015 Basic Long-term Disability'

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
			'330949960',
			D.Field1,												-- EmployeeID
			'0038',													-- Product,
			'00415552',												-- Policy,
			'0001',													-- Division,
			'004',													-- PolicyEligibilityGroupClass,
			'01',													-- Choice,
			Convert (VarChar,Cast (D.Field22 As DateTime),101),		-- EffectiveDateofEmployeeCoverage,
			Convert (VarChar,Cast (D.Field23 As DateTime),101),		-- CoverageTerminationDate,
			Case 
				When Field27 = 'H'  And D.Field24 < 5000.00 Then Replace(Str(Replace(Convert(Decimal(10,2), Convert(Money, IsNull(D.Field24,'0'))*40*52/12),'.',''),8), ' ', '0')
				Else Replace(Str(Replace(Convert(Decimal(10,2), Convert(Money, IsNull(D.Field24,'0'))/12),'.',''),8), ' ', '0')
			End,													-- Earnings,
			'MO ',													-- EarningsPeriod,
			'000000'												-- EmployeePostTaxContribution
		From DataIOGeneric D
		Where MapJobID = @intJobID
			And mapErrorCode Is Null
			And Field27 = 'H'
			---And Field19 = '2015 Basic Long-term Disability'						---Jay 2/25/16
			And Field19 like '%Basic Long-term Disability%'						---Jay 2/25/16
			And Not Exists (Select * From DataIOTCSCoverage D2 Where D2.mapJobID = D.mapJobID And D2.EmployeeID = D.Field1 And D2.Product = '0038')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Category Manager Level DOES NOT EQUAL CEO or EVP or SVP/CO or VP or Director and Category Employee Type = S and benefit product display name = 2015 Basic Short-term Disability
		and there is no additional row where the benefit product display name = 2015 Short Term Disability Buy-up -Salary
			Product code= 0016
			Policy # = 00415552
			Division = 0001
			PEG = 003
			Choice  = 01
			Contrib % = 000000
		*******************************************************************/
		Set @varLogMsg = 'Category Manager Level DOES NOT EQUAL CEO or EVP or SVP/CO or VP or Director and Category Employee Type = S and benefit product display name = 2015 Basic Short-term Disability and there is no 2015 Short Term Disability Buy-up -Salary'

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
			'330949960',
			D.Field1,												-- EmployeeID
			'0016',													-- Product,
			'00415552',												-- Policy,
			'0001',													-- Division,
			'003',													-- PolicyEligibilityGroupClass,
			'01',													-- Choice,
			Convert (VarChar,Cast (D.Field22 As DateTime),101),		-- EffectiveDateofEmployeeCoverage,
			Convert (VarChar,Cast (D.Field23 As DateTime),101),		-- CoverageTerminationDate,
			Case
				When Field27 = 'H'  And D.Field24 < 5000.00 Then Replace(Str(Replace(Convert(Decimal(10,2), Convert(Money, IsNull(D.Field24,'0'))*40),'.',''),8), ' ', '0')
				Else Replace(Str(Replace(Convert(Decimal(10,2), Convert(Money, IsNull(D.Field24,'0'))/52),'.',''),8), ' ', '0')
			End,													-- Earnings,
			'WK ',													-- EarningsPeriod,
			'000000'												-- EmployeePostTaxContribution
		From DataIOGeneric D
		Where MapJobID = @intJobID
			And mapErrorCode Is Null
			And Not Field26 In ('CEO','EVP','SVP/CO','VP','Director')
			And Field27 = 'S'
			---And Field19 = '2015 Basic Short-term Disability'						
			---And Not Exists (Select * From DataIOGeneric D2 Where D2.mapJobID = D.mapJobID And D2.Field1 = D.Field1 And D2.Field19 = '2015 Short Term Disability Buy-up -Salary')
			---Jay 2/25/2016
			And Field19 like '%Basic Short-term Disability%'						
			And Not Exists (Select * From DataIOGeneric D2 Where D2.mapJobID = D.mapJobID And D2.Field1 = D.Field1 And D2.Field19 like '%Short Term Disability Buy-up -Salary%')
			
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Category Manager Level DOES NOT EQUAL CEO or EVP or SVP/CO or VP or Director and the Category Employee Type = S and the benefit product display name = 2015 Basic Short-term Disability
		and there IS an additional row where the benefit product display name = 2015 Short Term Disability Buy-up -Salary
			Product code= 0016
			Policy # = 00415552
			Division = 0001
			PEG = 003
			Choice  = 02
			Contrib % 099999
		*******************************************************************/
		Set @varLogMsg = 'Category Manager Level DOES NOT EQUAL CEO or EVP or SVP/CO or VP or Director and the Category Employee Type = S and benefit product display name = 2015 Basic Short-term Disability and there IS a 2015 Short Term Disability Buy-up -Salary row'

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
			'330949960',
			D.Field1,												-- EmployeeID
			'0016',													-- Product,
			'00415552',												-- Policy,
			'0001',													-- Division,
			'003',													-- PolicyEligibilityGroupClass,
			'02',													-- Choice,
			Convert (VarChar,Cast (D.Field22 As DateTime),101),		-- EffectiveDateofEmployeeCoverage,
			Convert (VarChar,Cast (D.Field23 As DateTime),101),		-- CoverageTerminationDate,
			Case
				When Field27 = 'H'  And D.Field24 < 5000.00 Then Replace(Str(Replace(Convert(Decimal(10,2), Convert(Money, IsNull(D.Field24,'0'))*40),'.',''),8), ' ', '0')
				Else Replace(Str(Replace(Convert(Decimal(10,2), Convert(Money, IsNull(D.Field24,'0'))/52),'.',''),8), ' ', '0')
			End,													-- Earnings,
			'WK ',													-- EarningsPeriod,
			'099999'												-- EmployeePostTaxContribution
		From DataIOGeneric D
		Where MapJobID = @intJobID
			And mapErrorCode Is Null
			And Not Field26 In ('CEO','EVP','SVP/CO','VP','Director')
			And Field27 = 'S'
			---And Field19 = '2015 Basic Short-term Disability'				
			---And Exists (Select * From DataIOGeneric D2 Where D2.mapJobID = D.mapJobID And D2.Field1 = D.Field1 And D2.Field19 = '2015 Short Term Disability Buy-up -Salary')
			---Jay 2/25/2016
			And Field19 like '%Basic Short-term Disability%'											
			And Exists (Select * From DataIOGeneric D2 Where D2.mapJobID = D.mapJobID And D2.Field1 = D.Field1 And D2.Field19 like '%Short Term Disability Buy-up -Salary%')
		
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Category Manager Level DOES NOT EQUAL CEO or EVP or SVP/CO or VP or Director and the Category Employee Type = S and the benefit product display name = 2015 Basic Long-term Disability
		and there is no additional row where the benefit product display name = 2015 Long Term Disability Buy-up - Salary
			Product code= 0015
			Policy # = 00415552
			Division = 0001
			PEG = 003
			Choice  = 01
			Contrib % = 000000
		*******************************************************************/
		Set @varLogMsg = 'Category Manager Level DOES NOT EQUAL CEO or EVP or SVP/CO or VP or Director and the Category Employee Type = S and benefit product display name = 2015 Basic Long-term Disability and there is no 2015 Long Term Disability Buy-up - Salary row'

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
			'330949960',
			D.Field1,												-- EmployeeID
			'0015',													-- Product,
			'00415552',												-- Policy,
			'0001',													-- Division,
			'003',													-- PolicyEligibilityGroupClass,
			'01',													-- Choice,
			Convert (VarChar,Cast (D.Field22 As DateTime),101),		-- EffectiveDateofEmployeeCoverage,
			Convert (VarChar,Cast (D.Field23 As DateTime),101),		-- CoverageTerminationDate,
			Case 
				When Field27 = 'H'  And D.Field24 < 5000.00 Then Replace(Str(Replace(Convert(Decimal(10,2), Convert(Money, IsNull(D.Field24,'0'))*40*52/12),'.',''),8), ' ', '0')
				Else Replace(Str(Replace(Convert(Decimal(10,2), Convert(Money, IsNull(D.Field24,'0'))/12),'.',''),8), ' ', '0')
			End,													-- Earnings,
			'MO ',													-- EarningsPeriod,
			'000000'												-- EmployeePostTaxContribution
		From DataIOGeneric D
		Where MapJobID = @intJobID
			And mapErrorCode Is Null
			And Not Field26 In ('CEO','EVP','SVP/CO','VP','Director')
			And Field27 = 'S'
			---And Field19 = '2015 Basic Long-term Disability'
			---And Not Exists (Select * From DataIOGeneric D2 Where D2.mapJobID = D.mapJobID And D2.Field1 = D.Field1 And D2.Field19 = '2015 Long Term Disability Buy-up - Salary')
			---Jay 2/25/2016
			And Field19 like '%Basic Long-term Disability%'
			And Not Exists (Select * From DataIOGeneric D2 Where D2.mapJobID = D.mapJobID And D2.Field1 = D.Field1 And D2.Field19 like '%Long Term Disability Buy-up - Salary%')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Category Manager Level DOES NOT EQUAL CEO or EVP or SVP/CO or VP or Director and the Category Employee Type = S and the benefit product display name = 2015 Basic Long-term Disability
		and there IS an additional row where the benefit product display name = 2015 Long Term Disability Buy-up - Salary
			Product code= 0015
			Policy # = 00415552
			Division = 0001
			PEG = 003
			Choice  = 02
			Contrib % 099999
		*******************************************************************/
		Set @varLogMsg = 'Category Manager Level DOES NOT EQUAL CEO or EVP or SVP/CO or VP or Director and the Category Employee Type = S and benefit product display name = 2015 Basic Long-term Disability and there IS a 2015 Long Term Disability Buy-up - Salary row'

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
			'330949960',
			D.Field1,												-- EmployeeID
			'0015',													-- Product,
			'00415552',												-- Policy,
			'0001',													-- Division,
			'003',													-- PolicyEligibilityGroupClass,
			'02',													-- Choice,
			Convert (VarChar,Cast (D.Field22 As DateTime),101),		-- EffectiveDateofEmployeeCoverage,
			Convert (VarChar,Cast (D.Field23 As DateTime),101),		-- CoverageTerminationDate,
			Case 
				When Field27 = 'H'  And D.Field24 < 5000.00 Then Replace(Str(Replace(Convert(Decimal(10,2), Convert(Money, IsNull(D.Field24,'0'))*40*52/12),'.',''),8), ' ', '0')
				Else Replace(Str(Replace(Convert(Decimal(10,2), Convert(Money, IsNull(D.Field24,'0'))/12),'.',''),8), ' ', '0')
			End,													-- Earnings,
			'MO ',													-- EarningsPeriod,
			'099999'												-- EmployeePostTaxContribution
		From DataIOGeneric D
		Where MapJobID = @intJobID
			And mapErrorCode Is Null
			And Not Field26 In ('CEO','EVP','SVP/CO','VP','Director')
			And Field27 = 'S'
			---And Field19 = '2015 Basic Long-term Disability'
			---And Exists (Select * From DataIOGeneric D2 Where D2.mapJobID = D.mapJobID And D2.Field1 = D.Field1 And D2.Field19 = '2015 Long Term Disability Buy-up - Salary')
			---Jay 2/25/2016
			And Field19 like '%Basic Long-term Disability%'
			And Exists (Select * From DataIOGeneric D2 Where D2.mapJobID = D.mapJobID And D2.Field1 = D.Field1 And D2.Field19 like '%Long Term Disability Buy-up - Salary%')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Benefit Product Display Name = 2015 Voluntary Short-term Disability
			Product Code = 0031
			Policy # = 00415553
			Division = 0001
			PEG = 001
			Choice = 01 
			EE Contrib% = 100000
			Earnings is calculated as Benefit Earnings Amount x 40
			Earnings Period is set at WK
		*******************************************************************/
		Set @varLogMsg = 'Benefit Product Display Name = 2015 Voluntary Short-term Disability'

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
			'330949960',
			D.Field1,												-- EmployeeID
			'0031',													-- Product,
			'00415553',												-- Policy,
			'0001',													-- Division,
			'001',													-- PolicyEligibilityGroupClass,
			'01',													-- Choice,
			Convert (VarChar,Cast (D.Field22 As DateTime),101),		-- EffectiveDateofEmployeeCoverage,
			Convert (VarChar,Cast (D.Field23 As DateTime),101),		-- CoverageTerminationDate,
			Case
				When Field27 = 'H'  And D.Field24 < 5000.00 Then Replace(Str(Replace(Convert(Decimal(10,2), Convert(Money, IsNull(D.Field24,'0'))*40),'.',''),8), ' ', '0')
				Else Replace(Str(Replace(Convert(Decimal(10,2), Convert(Money, IsNull(D.Field24,'0'))/52),'.',''),8), ' ', '0')
			End,													-- Earnings,
			'WK ',													-- EarningsPeriod,
			'100000'												-- EmployeePostTaxContribution
		From DataIOGeneric D
		Where MapJobID = @intJobID
			And mapErrorCode Is Null
			---And Field19 = '2015 Voluntary Short-term Disability'					---Jay 2/25/2016
			And Field19 like '%Voluntary Short-term Disability%'					---Jay 2/25/2016

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Benefit Product Display Name = 2015 Voluntary Long-Term Disability
			Product Code = 0038
			Policy # = 00415553
			Division = 0001
			PEG = 001
			Choice = 01
			EE Contrib% = 100000
			Earnings is calculated as (Benefit Earnings Amount x 40 x 52)/12
			Earnings Period is set at MO
		*******************************************************************/
		Set @varLogMsg = 'Benefit Product Display Name = 2015 Voluntary Long-Term Disability'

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
			'330949960',
			D.Field1,												-- EmployeeID
			'0038',													-- Product,
			'00415553',												-- Policy,
			'0001',													-- Division,
			'001',													-- PolicyEligibilityGroupClass,
			'01',													-- Choice,
			Convert (VarChar,Cast (D.Field22 As DateTime),101),		-- EffectiveDateofEmployeeCoverage,
			Convert (VarChar,Cast (D.Field23 As DateTime),101),		-- CoverageTerminationDate,
			Case 
				When Field27 = 'H'  And D.Field24 < 5000.00 Then Replace(Str(Replace(Convert(Decimal(10,2), Convert(Money, IsNull(D.Field24,'0'))*40*52/12),'.',''),8), ' ', '0')
				Else Replace(Str(Replace(Convert(Decimal(10,2), Convert(Money, IsNull(D.Field24,'0'))/12),'.',''),8), ' ', '0')
			End,													-- Earnings,
			'MO ',													-- EarningsPeriod,
			'100000'												-- EmployeePostTaxContribution
		From DataIOGeneric D
		Where MapJobID = @intJobID
			And mapErrorCode Is Null
			---And Field19 = '2015 Voluntary Long-Term Disability'					---Jay 2/25/2016
			And Field19 like '%Voluntary Long-Term Disability%'					---Jay 2/25/2016

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Update Trailer Counts
		*******************************************************************/
		Set @varLogMsg = 'Update Trailer Counts'

		Update T
			Set	T.TotalIndividualBasicDataRecords = Right ('000000000' + Convert (VarChar,(Select Count (*) From DataIOTCSDemo D Where D.mapJobID = @intJobID)),9),
				T.TotalCoverageRecords			  = Right ('0000000000' + Convert (VarChar,(Select Count (*) From DataIOTCSCoverage C Where C.mapJobID = @intJobID)),10)

		From DataIOTCSTrailer T
		Where	T.mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	End Try
	
	Begin Catch
		--Get the SP name
		Select @varSPName = object_name(@@procid)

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
