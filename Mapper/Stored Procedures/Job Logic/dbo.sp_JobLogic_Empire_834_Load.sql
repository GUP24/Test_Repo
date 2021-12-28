Create Procedure stage.sp_JobLogic_Empire_834_Load (
	@intEmployersID as int,
	@intJobsID as int,
	@intLogLoadID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/*************************************************************************
	Purpose : This Proc performs Job specific logic for the Empire 834 Load

	Inputs : EmployersID
	JobID
	LoadLogID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Sean Macklin 15-Aug-2016

	History:

	Notes:

	Sample:

	Declare @intEmployersID int
	Declare @intJobsID int
	Declare @intLogLoadID int
	Declare @intTestMode int
	Declare @intAuditMode int
	Declare @intTrackChanges int

	Set @intEmployersID = xx
	Set @intJobsID = xxx
	Set @intLogLoadID = -1
	Set @intTestMode = 1
	Set @intAuditMode = 0
	Set @intTrackChanges = 0


	EXEC sp_JobLogic_Empire_834_Load @intEmployersID,
			@intJobsID,
			@intLogLoadID,
			@intTestMode,
			@intAuditMode,
			@intTrackChanges
	*************************************************************************/
	Set NoCount On

	Declare @varLogMsg varchar(500)
	Declare @varStoredProc varchar(200)

	Declare @varTableName varchar(100)
	Declare @intLoopID2100A int
	Declare @intLoopID2100C int
	Declare @intRecordCount int
	Declare @intMinRecordID int

	Begin Try

		Set @varStoredProc = OBJECT_NAME(@@PROCID)		 

		Set @varTableName = 'DataOutEmpireeEnroll2'

		/*************************************************************************
		Set MapLoopID for Loop 2100A
		*************************************************************************/

		Set @intLoopID2100A = 108
		Set @intLoopID2100C = 110

		/*************************************************************************
		Mark Term And Active Coverage Records
		*************************************************************************/
		Set @varLogMsg = 'Mark Term And Active Coverage Records'

		Update HD
			Set AdditionalInformation = 'T'
		From DataIn834HD HD
		Inner Join DataIn834DTP DTP
			On	DTP.mapJobsID = HD.mapJobsID
			And	DTP.mapEmployersID = HD.mapEmployersID
			And	DTP.ParentRecordID = HD.RecordID
		Where	HD.mapJobsID = @intJobsID
			And	HD.mapEmployersID = @intEmployersID
			And	DTP.DTP01_Date_Time_Qualifier = '349'

		Update HD
			Set AdditionalInformatiOn = 'A'
		From DataIn834HD HD
		Inner Join DataIn834DTP DTP
			On DTP.mapJobsID = HD.mapJobsID
			And	DTP.mapEmployersID = HD.mapEmployersID
			And	DTP.ParentRecordID = HD.RecordID
		Where	HD.mapJobsID = @intJobsID
			And	HD.mapEmployersID = @intEmployersID
			And	HD.AdditionalInformatiOn Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@@rowcount)
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Set Process Orders
		*************************************************************************/
		Set @varLogMsg = 'Set Process Orders'

		Update HD
			Set ProcessOrder = RecordID - ((Select Min(RecordID) From DataIn834HD HD2 Where HD2.ParentRecordID = HD.ParentRecordID) - 1)
		From DataIn834HD HD
		Where	HD.mapJobsID = @intJobsID
			And	HD.mapEmployersID = @intEmployersID

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@@rowcount)
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
		/*************************************************************************
		Clear Table
		*************************************************************************/
		Set @varLogMsg = 'Clear Table'

		Delete
		From DataOutEmpireeEnroll2
		Where	mapJobsID = @intJobsID
			And	mapEmployersID = @intEmployersID

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@@rowcount)
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
		/*************************************************************************
		Remove Soft Spaces From DataIn834 Tables
		*************************************************************************/
		Set @varLogMsg = 'Remove Soft Spaces From DataIn834 Tables'
		
		Update REF
			Set REF.REF02_Reference_Ident = LTRIM(RTRIM(REPLACE(REF.REF02_Reference_Ident, CHAR(13), CHAR(32))))
		From DataIn834REF REF
		Where	REF.REF01_Reference_Ident_Qual = 'DX' And	REF.mapJobsID = @intJobsID
			And	REF.mapEmployersID = @intEmployersID

		Update HD
			Set HD.HD04_Plan_Cvrg_DescriptiOn = LTRIM(RTRIM(REPLACE(HD.HD04_Plan_Cvrg_Description, CHAR(13), CHAR(32))))
		From DataIn834HD HD
		Where	HD.mapJobsID = @intJobsID
			And	HD.mapEmployersID = @intEmployersID

		Update DTP
			Set DTP.DTP03_Date_Time_Period = LTRIM(RTRIM(REPLACE(DTP.DTP03_Date_Time_Period, CHAR(13), CHAR(32))))
		From DataIn834DTP DTP
		Where	DTP.mapJobsID = @intJobsID
			And	DTP.mapEmployersID = @intEmployersID

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@@rowcount)
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Build Dependent List
		*************************************************************************/
		Set @varLogMsg = 'Build Dependent List'

		Select
			INSEmp.EmployeeID,
			NM1Dep.NM104_Name_First As DentalDependentFirstName,
			NM1Dep.NM105_Name_Middle As DentalDependentMiddleName,
			NM1Dep.NM103_Name_Last_Org_Name As DentalDependentLastName,
			NM1Dep.NM107_Name_Suffix As DentalDependentSuffix,
			NM1Dep.NM109_ID_Code As DentalDependentSsn,
			Convert(varchar(10), Convert(datetime, DTPEffDep.DTP03_Date_Time_Period),121) As DentalDependentEffDate,
			Convert(varchar(10), Convert(datetime, DTPCancDep.DTP03_Date_Time_Period),121) As DentalDependentTermDate,
			DMGDep.DMG03_Gender_Code As DentalDependentGender,
			Convert(varchar(10), Convert(datetime, DMGDep.DMG02_Date_Time_Period),121) As DentalDependentDob,
			Case DMGDep.DMG03_Gender_Code
				When 'F' Then
					Case INSDep.INS02_Individual_Relat_Code
						When 01 Then 'W'
						When 19 Then 'D'
					End
				When 'M' Then
					Case INSDep.INS02_Individual_Relat_Code
						When 01 Then 'H'
						When 19 Then 'S'
					End
			End As DentalDependentRelationship,
			ROW_NUMBER() Over (Partition By INSEmp.EmployeeID Order By Convert(datetime, DMGDep.DMG02_Date_Time_Period), NM1Dep.NM104_Name_First, NM1Dep.NM105_Name_Middle, NM1Dep.NM103_Name_Last_Org_Name) As DepRank
		Into #TmpDependents
		From DataIn834INS INSEmp
		Inner Join DataIn834INS INSDep
			On	INSDep.mapJobsID = INSEmp.mapJobsID
			And	INSDep.mapEmployersID = INSEmp.mapEmployersID
			And INSDep.EmployeeID = INSEmp.EmployeeID
			And INSDep.INS02_Individual_Relat_Code	= '19'
		Left Join DataIn834NM1 NM1Dep
			On	NM1Dep.ParentRecordID = INSDep.RecordID
			And	NM1Dep.mapJobsID = INSEmp.mapJobsID
			And	NM1Dep.mapEmployersID = INSEmp.mapEmployersID
			And	NM1Dep.NM101_Entity_ID_Code = 'IL'
		Left Join DataIn834DMG DMGDep
			On	DMGDep.ParentRecordID = NM1Dep.ParentRecordID
			And	DMGDep.mapJobsID = INSEmp.mapJobsID
			And	DMGDep.mapEmployersID = INSEmp.mapEmployersID
		Left Join DataIn834DTP DTPEffDep
			On	DTPEffDep.mapJobsID = INSEmp.mapJobsID
			And	DTPEffDep.mapEmployersID = INSEmp.mapEmployersID
			And	DTPEffDep.ParentRecordID = InsDep.ParentRecordID
			And	DTPEffDep.DTP01_Date_Time_Qualifier = '348'
		Left Join DataIn834DTP DTPCancDep
			On	DTPCancDep.mapJobsID = INSEmp.mapJobsID
			And	DTPCancDep.mapEmployersID = INSEmp.mapEmployersID
			And	DTPCancDep.ParentRecordID = InsDep.ParentRecordID
			And	DTPCancDep.DTP01_Date_Time_Qualifier = '349'
		Where INSEmp.mapJobsID = @intJobsID
			And INSEmp.INS02_Individual_Relat_Code	= '18'

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@@rowcount)
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Add INS Records to DataOutEmpireeEnroll2
		*************************************************************************/
		Set @varLogMsg = 'Add INS Records to DataOutEmpireeEnroll2'

		Insert Into DataOutEmpireeEnroll2 (
			mapJobsID,
			mapEmployersID,
			mapFileLoadLogID,
			EmployeeID,
			ParentRecordID,
			Policy,
			Division,
			MemberID,
			Address1,
			Address2,
			City,
			State,
			Country,
			PostalCode,
			DateOfHire,
			FirstName,
			MiddleName,
			LastName,
			Suffix,
			Gender,
			DateOfBirth,
			SpouseFirstName,
			SpouseMiddleName,
			SpouseLastName,
			SpouseSuffix,
			SpouseGender,
			SpouseDateOfBirth,
			SpouseSSN,
			SpouseEffectiveDate,
			SpouseTermDate,
			Class,
			SignatureDate,
			EffectiveDate,
			eevBenefitIDTerm,
			eevPlanCodeTerm,
			BenefitQualifyingDate,
			BenefitSelection,
			DentalDependentFirstName1,
			DentalDependentMiddleName1,
			DentalDependentLastName1,
			DentalDependentSuffix1,
			DentalDependentSsn1,
			DentalDependentEffDate1,
			DentalDependentTermDate1,
			DentalDependentGender1,
			DentalDependentDob1,
			DentalDependentRelationship1,
			DentalDependentFirstName2,
			DentalDependentMiddleName2,
			DentalDependentLastName2,
			DentalDependentSuffix2,
			DentalDependentSsn2,
			DentalDependentEffDate2,
			DentalDependentTermDate2,
			DentalDependentGender2,
			DentalDependentDob2,
			DentalDependentRelationship2,
			DentalDependentFirstName3,
			DentalDependentMiddleName3,
			DentalDependentLastName3,
			DentalDependentSuffix3,
			DentalDependentSsn3,
			DentalDependentEffDate3,
			DentalDependentTermDate3,
			DentalDependentGender3,
			DentalDependentDob3,
			DentalDependentRelationship3,
			DentalDependentFirstName4,
			DentalDependentMiddleName4,
			DentalDependentLastName4,
			DentalDependentSuffix4,
			DentalDependentSsn4,
			DentalDependentEffDate4,
			DentalDependentTermDate4,
			DentalDependentGender4,
			DentalDependentDob4,
			DentalDependentRelationship4,
			DentalDependentFirstName5,
			DentalDependentMiddleName5,
			DentalDependentLastName5,
			DentalDependentSuffix5,
			DentalDependentSsn5,
			DentalDependentEffDate5,
			DentalDependentTermDate5,
			DentalDependentGender5,
			DentalDependentDob5,
			DentalDependentRelationship5,
			DentalDependentFirstName6,
			DentalDependentMiddleName6,
			DentalDependentLastName6,
			DentalDependentSuffix6,
			DentalDependentSsn6,
			DentalDependentEffDate6,
			DentalDependentTermDate6,
			DentalDependentGender6,
			DentalDependentDob6,
			DentalDependentRelationship6,
			DentalDependentFirstName7,
			DentalDependentMiddleName7,
			DentalDependentLastName7,
			DentalDependentSuffix7,
			DentalDependentSsn7,
			DentalDependentEffDate7,
			DentalDependentTermDate7,
			DentalDependentGender7,
			DentalDependentDob7,
			DentalDependentRelationship7,
			DentalDependentFirstName8,
			DentalDependentMiddleName8,
			DentalDependentLastName8,
			DentalDependentSuffix8,
			DentalDependentSsn8,
			DentalDependentEffDate8,
			DentalDependentTermDate8,
			DentalDependentGender8,
			DentalDependentDob8,
			DentalDependentRelationship8,
			DentalDependentFirstName9,
			DentalDependentMiddleName9,
			DentalDependentLastName9,
			DentalDependentSuffix9,
			DentalDependentSsn9,
			DentalDependentEffDate9,
			DentalDependentTermDate9,
			DentalDependentGender9,
			DentalDependentDob9,
			DentalDependentRelationship9,
			DentalDependentFirstName10,
			DentalDependentMiddleName10,
			DentalDependentLastName10,
			DentalDependentSuffix10,
			DentalDependentSsn10,
			DentalDependentEffDate10,
			DentalDependentTermDate10,
			DentalDependentGender10,
			DentalDependentDob10,
			DentalDependentRelationship10)
		Select Distinct
			@intJobsID,
			@intEmployersID,
			@intLogLoadID,
			INSEmp.EmployeeID,
			INSEmp.RecordID,
			'670574',																		-- Policy
			REFDiv.REF02_Reference_Ident,													-- Division
			Case
				When IsNull (NM1.NM109_ID_Code,'') = '' Then '000000000'
				Else NM1.NM109_ID_Code
			End,																			-- MemberId
			Left (N3.N301_Address_Information,40),											-- Address1
			Left (N3.N302_Address_Information,40),											-- Address2
			N4.N401_City_Name,																-- City
			N4.N402_State_Or_Prov_Code,														-- State
			'USA',																			-- Country
			N4.N403_Postal_Code,															-- PostalCode
			Convert(varchar(10), Convert(datetime, DTPHire.DTP03_Date_Time_Period),121),	-- DateOfHire
			NM1Emp.NM104_Name_First,														-- FirstName
			NM1Emp.NM105_Name_Middle,														-- MiddleName
			NM1Emp.NM103_Name_Last_Org_Name,												-- LastName
			NM1Emp.NM107_Name_Suffix,														-- Suffix
			DMGEmp.DMG03_Gender_Code,														-- Gender
			Convert(varchar(10), Convert(datetime, DMGEmp.DMG02_Date_Time_Period),121),		-- DateOfBirth
			NM1Sp.NM104_Name_First,															-- SpouseFirstName
			NM1Sp.NM105_Name_Middle,														-- SpouseMiddleName
			NM1Sp.NM103_Name_Last_Org_Name,													-- SpouseLastName
			NM1Sp.NM107_Name_Suffix,														-- SpouseSuffix
			DMGSp.DMG03_Gender_Code,														-- SpouseGender
			Convert(varchar(10), Convert(datetime, DMGSp.DMG02_Date_Time_Period),121),		-- SpouseDateOfBirth
			NM1Sp.NM109_ID_Code,															-- SpouseSSN
			Convert(varchar(10), Convert(datetime, DTPEffSp.DTP03_Date_Time_Period),121),	-- SpouseEffectiveDate
			Convert(varchar(10), Convert(datetime, DTPCancSp.DTP03_Date_Time_Period),121),	-- SpouseTermDate
			'0010',																			-- Class
			Convert(varchar(10), Convert(datetime, DTPEffEmp.DTP03_Date_Time_Period),121),	-- SignatureDate
			Convert(varchar(10), Convert(datetime, DTPEffEmp.DTP03_Date_Time_Period),121),	-- EffectiveDate
			'OQ',																			-- eevBenefitIDTerm
			REF.REF02_Reference_Ident,														-- eevPlanCodeTerm
			Null,																			-- BenefitQualifyingDate
			Case When REF.REF02_Reference_Ident Like 'DENT%' Then 'Y' Else 'N' End,			-- BenefitSelection
			Dep1.DentalDependentFirstName,
			Dep1.DentalDependentMiddleName,
			Dep1.DentalDependentLastName,
			Dep1.DentalDependentSuffix,
			Dep1.DentalDependentSsn,
			Dep1.DentalDependentEffDate,
			Dep1.DentalDependentTermDate,
			Dep1.DentalDependentGender,
			Dep1.DentalDependentDob,
			Dep1.DentalDependentRelationship,
			Dep2.DentalDependentFirstName,
			Dep2.DentalDependentMiddleName,
			Dep2.DentalDependentLastName,
			Dep2.DentalDependentSuffix,
			Dep2.DentalDependentSsn,
			Dep2.DentalDependentEffDate,
			Dep2.DentalDependentTermDate,
			Dep2.DentalDependentGender,
			Dep2.DentalDependentDob,
			Dep2.DentalDependentRelationship,
			Dep3.DentalDependentFirstName,
			Dep3.DentalDependentMiddleName,
			Dep3.DentalDependentLastName,
			Dep3.DentalDependentSuffix,
			Dep3.DentalDependentSsn,
			Dep3.DentalDependentEffDate,
			Dep3.DentalDependentTermDate,
			Dep3.DentalDependentGender,
			Dep3.DentalDependentDob,
			Dep3.DentalDependentRelationship,
			Dep4.DentalDependentFirstName,
			Dep4.DentalDependentMiddleName,
			Dep4.DentalDependentLastName,
			Dep4.DentalDependentSuffix,
			Dep4.DentalDependentSsn,
			Dep4.DentalDependentEffDate,
			Dep4.DentalDependentTermDate,
			Dep4.DentalDependentGender,
			Dep4.DentalDependentDob,
			Dep4.DentalDependentRelationship,
			Dep5.DentalDependentFirstName,
			Dep5.DentalDependentMiddleName,
			Dep5.DentalDependentLastName,
			Dep5.DentalDependentSuffix,
			Dep5.DentalDependentSsn,
			Dep5.DentalDependentEffDate,
			Dep5.DentalDependentTermDate,
			Dep5.DentalDependentGender,
			Dep5.DentalDependentDob,
			Dep5.DentalDependentRelationship,
			Dep6.DentalDependentFirstName,
			Dep6.DentalDependentMiddleName,
			Dep6.DentalDependentLastName,
			Dep6.DentalDependentSuffix,
			Dep6.DentalDependentSsn,
			Dep6.DentalDependentEffDate,
			Dep6.DentalDependentTermDate,
			Dep6.DentalDependentGender,
			Dep6.DentalDependentDob,
			Dep6.DentalDependentRelationship,
			Dep7.DentalDependentFirstName,
			Dep7.DentalDependentMiddleName,
			Dep7.DentalDependentLastName,
			Dep7.DentalDependentSuffix,
			Dep7.DentalDependentSsn,
			Dep7.DentalDependentEffDate,
			Dep7.DentalDependentTermDate,
			Dep7.DentalDependentGender,
			Dep7.DentalDependentDob,
			Dep7.DentalDependentRelationship,
			Dep8.DentalDependentFirstName,
			Dep8.DentalDependentMiddleName,
			Dep8.DentalDependentLastName,
			Dep8.DentalDependentSuffix,
			Dep8.DentalDependentSsn,
			Dep8.DentalDependentEffDate,
			Dep8.DentalDependentTermDate,
			Dep8.DentalDependentGender,
			Dep8.DentalDependentDob,
			Dep8.DentalDependentRelationship,
			Dep9.DentalDependentFirstName,
			Dep9.DentalDependentMiddleName,
			Dep9.DentalDependentLastName,
			Dep9.DentalDependentSuffix,
			Dep9.DentalDependentSsn,
			Dep9.DentalDependentEffDate,
			Dep9.DentalDependentTermDate,
			Dep9.DentalDependentGender,
			Dep9.DentalDependentDob,
			Dep9.DentalDependentRelationship,
			Dep10.DentalDependentFirstName,
			Dep10.DentalDependentMiddleName,
			Dep10.DentalDependentLastName,
			Dep10.DentalDependentSuffix,
			Dep10.DentalDependentSsn,
			Dep10.DentalDependentEffDate,
			Dep10.DentalDependentTermDate,
			Dep10.DentalDependentGender,
			Dep10.DentalDependentDob,
			Dep10.DentalDependentRelationship
		From DataIn834GS GS
		Inner Join DataIn834INS INSEmp
			On	GS.mapJobsID = INSEmp.mapJobsID
			And	GS.mapEmployersID = INSEmp.mapEmployersID
			And INSEmp.INS02_Individual_Relat_Code	= '18'
		Inner Join DataIn834HD HD
			On HD.mapJobsID = GS.mapJobsID
			And	HD.mapEmployersID = INSEmp.mapEmployersID
			And	HD.ParentRecordID = INSEmp.RecordID
		Inner Join DataIn834REF REF
			On REF.mapJobsID = INSEmp.mapJobsID
			And	REF.mapEmployersID = INSEmp.mapEmployersID
			And	REF.ParentRecordID = HD.RecordID
			And REF.REF01_Reference_Ident_Qual = '1L'
		Inner Join DataIn834REF REFDiv
			On REFDiv.mapJobsID = INSEmp.mapJobsID
			And	REFDiv.mapEmployersID = INSEmp.mapEmployersID
			And	REFDiv.ParentRecordID = HD.RecordID
			And REFDiv.REF01_Reference_Ident_Qual = '23'
		Inner Join DataIn834NM1 NM1
			On	NM1.ParentRecordID = INSEmp.RecordID
			And	NM1.mapJobsID = GS.mapJobsID
			And	NM1.mapEmployersID = GS.mapEmployersID
			And	NM1.NM101_Entity_ID_Code = 'IL'
/**Employee Detail*/
		Inner Join DataIn834NM1 NM1Emp
			On	NM1Emp.ParentRecordID = INSEmp.RecordID
			And	NM1Emp.mapJobsID = GS.mapJobsID
			And	NM1Emp.mapEmployersID = GS.mapEmployersID
			And	NM1Emp.NM101_Entity_ID_Code = 'IL'
		Left Join DataIn834DTP DTPHire
			On	DTPHire.mapJobsID = GS.mapJobsID
			And	DTPHire.mapEmployersID = INSEmp.mapEmployersID
			And	DTPHire.ParentRecordID = INSEmp.RecordID
			And	DTPHire.DTP01_Date_Time_Qualifier = '336'
		Left Join DataIn834DMG DMGEmp
			On	DMGEmp.ParentRecordID = NM1Emp.ParentRecordID
			And	DMGEmp.mapJobsID = GS.mapJobsID
			And	DMGEmp.mapEmployersID = GS.mapEmployersID
		Left Join DataIn834DTP DTPEffEmp
			On	DTPEffEmp.mapJobsID = GS.mapJobsID
			And	DTPEffEmp.mapEmployersID = INSEmp.mapEmployersID
			And	DTPEffEmp.ParentRecordID = INSEmp.RecordID
			And	DTPEffEmp.DTP01_Date_Time_Qualifier = '348'
		Left Join DataIn834DTP DTPCancEmp
			On	DTPCancEmp.mapJobsID = GS.mapJobsID
			And	DTPCancEmp.mapEmployersID = INSEmp.mapEmployersID
			And	DTPCancEmp.ParentRecordID = INSEmp.RecordID
			And	DTPCancEmp.DTP01_Date_Time_Qualifier = '349'
/***Spouse Detail*/
		Left Join DataIn834INS INSSp
			On	GS.mapJobsID = INSSp.mapJobsID
			And	GS.mapEmployersID = INSSp.mapEmployersID
			And INSEmp.EmployeeID = INSSp.EmployeeID
			And INSSp.INS02_Individual_Relat_Code	= '01'
		Left  Join DataIn834NM1 NM1Sp
			On	NM1Sp.ParentRecordID = INSSp.RecordID
			And	NM1Sp.mapJobsID = GS.mapJobsID
			And	NM1Sp.mapEmployersID = GS.mapEmployersID
			And	NM1Sp.NM101_Entity_ID_Code = 'IL'
		Left Join DataIn834DMG DMGSp
			On	DMGSp.ParentRecordID = NM1Sp.ParentRecordID
			And	DMGSp.mapJobsID = GS.mapJobsID
			And	DMGSp.mapEmployersID = GS.mapEmployersID
		Left Join DataIn834DTP DTPEffSp
			On	DTPEffSp.mapJobsID = GS.mapJobsID
			And	DTPEffSp.mapEmployersID = INSEmp.mapEmployersID
			And	DTPEffSp.ParentRecordID = INSSp.RecordID
			And	DTPEffSp.DTP01_Date_Time_Qualifier = '348'
		Left Join DataIn834DTP DTPCancSp
			On	DTPCancSp.mapJobsID = GS.mapJobsID
			And	DTPCancSp.mapEmployersID = INSEmp.mapEmployersID
			And	DTPCancSp.ParentRecordID = INSSp.RecordID
			And	DTPCancSp.DTP01_Date_Time_Qualifier = '349'
		Left Join DataIn834N3 N3
			On	N3.ParentRecordID = INSEmp.RecordID
			And	N3.mapJobsID = GS.mapJobsID
			And	N3.mapEmployersID = GS.mapEmployersID
			And	N3.mapLoopID = @intLoopID2100A
		Left Join DataIn834N4 N4
			On	N4.ParentRecordID = INSEmp.RecordID
			And	N4.mapJobsID = GS.mapJobsID
			And	N4.mapEmployersID = GS.mapEmployersID
			And	N4.mapLoopID = @intLoopID2100A
		Left Join #TmpDependents Dep1
			On	Dep1.EmployeeID = INSEmp.EmployeeID
			And	Dep1.DepRank = 1
		Left Join #TmpDependents Dep2
			On	Dep2.EmployeeID = INSEmp.EmployeeID
			And	Dep2.DepRank = 2
		Left Join #TmpDependents Dep3
			On	Dep3.EmployeeID = INSEmp.EmployeeID
			And	Dep3.DepRank = 3
		Left Join #TmpDependents Dep4
			On	Dep4.EmployeeID = INSEmp.EmployeeID
			And	Dep4.DepRank = 4
		Left Join #TmpDependents Dep5
			On	Dep5.EmployeeID = INSEmp.EmployeeID
			And	Dep5.DepRank = 5
		Left Join #TmpDependents Dep6
			On	Dep6.EmployeeID = INSEmp.EmployeeID
			And	Dep6.DepRank = 6
		Left Join #TmpDependents Dep7
			On	Dep7.EmployeeID = INSEmp.EmployeeID
			And	Dep7.DepRank = 7
		Left Join #TmpDependents Dep8
			On	Dep8.EmployeeID = INSEmp.EmployeeID
			And	Dep8.DepRank = 8
		Left Join #TmpDependents Dep9
			On	Dep9.EmployeeID = INSEmp.EmployeeID
			And	Dep9.DepRank = 9
		Left Join #TmpDependents Dep10
			On	Dep10.EmployeeID = INSEmp.EmployeeID
			And	Dep10.DepRank = 10


		Where	INSEmp.mapJobsID = @intJobsID
			And	INSEmp.mapEmployersID = @intEmployersID

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@@rowcount)
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Add Termination Date to DataOutEmpireeEnroll2
		*************************************************************************/
		Set @varLogMsg = 'Add Termination Date to DataOutEmpireeEnroll2'

		Update DO
--			Set TerminationDate = Convert(varchar(10), Convert(datetime, DTP.DTP03_Date_Time_Period),121),
			Set TerminationDate = Convert(varchar(10), DateAdd (dd,-1*day (Convert(datetime, DTP.DTP03_Date_Time_Period)),dateadd (mm,1,Convert(datetime, DTP.DTP03_Date_Time_Period))),121),
				TerminationReason = 'TE'
		From DataOutEmpireeEnroll2 DO
		Inner Join DataIn834INS INSEmp
			On	INSEmp.mapJobsID = Do.mapJobsID 
			And	INSEmp.mapEmployersID = Do.mapEmployersID
			And INSEmp.EmployeeID = Do.EmployeeID
			And INSEmp.INS02_Individual_Relat_Code	= '18'
		Inner Join DataIn834DTP DTP
			On	DTP.mapJobsID = DO.mapJobsID
			And	DTP.mapEmployersID = DO.mapEmployersID
			And	DTP.ParentRecordID = INSEmp.RecordID
		Where	DO.mapJobsID = @intJobsID
			And	DO.mapEmployersID = @intEmployersID
			And	DTP.DTP01_Date_Time_Qualifier = '337'

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@@rowcount)
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


		/*************************************************************************
		Change Logic
		*************************************************************************/
		If @intTrackChanges = 1
		Begin
			/*****************************************************************
			Flag the New Records with an N And changes with a C
			*****************************************************************/
			Set @varLogMsg = 'Flag the New Records with an N and changes with a C'


			Exec sp_Change_Mark_New_Records @intEmployersId,
				@intJobsID,
				'And	(B.ActionFlag <> ''M'' OR B.ActionFlag Is Null) And A.MemberId = B.MemberId And A.eevPlanCodeTerm = B.eevPlanCodeTerm',
--				'And	(B.ActionFlag <> ''M'' OR B.ActionFlag Is Null) And A.MemberId = B.MemberId And A.eevPlanCodeTerm = B.eevPlanCodeTerm And IsNull (A.DentalDependentFirstName, A.FirstName) = IsNull (B.DentalDependentFirstName, B.FirstName) And IsNull (A.DentalDependentLastName, A.LastName) = IsNull (B.DentalDependentLastName, B.LastName)',
				0,
				0,
				'EmployeeID'

			Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@@rowcount)
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

		End

		/*************************************************************************
		Set NewMemberID for MemberID changes
		*************************************************************************/
		Set @varLogMsg = 'Set NewMemberID for MemberID changes'

		Update DO
			Set NewMemberID = DO.MemberID,
				MemberID = ADO.MemberID
		From DataOutEmpireeEnroll2 DO
		Inner Join ArchiveDataOutEmpireeEnroll2 ADO
			On	DO.EmployeeID = ADO.EmployeeID
			And DO.MemberId = ADO.MemberId
			And DO.eevPlanCodeTerm = ADO.eevPlanCodeTerm
		Where	DO.mapJobsID = @intJobsID
			And	DO.mapEmployersID = @intEmployersID
			And	DO.MemberID <> ADO.MemberID
			And	DO.ActionFlag = 'C'

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@@rowcount)
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Set PriDiv for changes to Division
		*************************************************************************/
		Set @varLogMsg = 'Set PriDiv for changes to Division'

		Update DO
			Set PriDiv = ADO.Division
		From DataOutEmpireeEnroll2 DO
		Inner Join ArchiveDataOutEmpireeEnroll2 ADO
			On	DO.EmployeeID = ADO.EmployeeID
			And DO.MemberId = ADO.MemberId
			And DO.eevPlanCodeTerm = ADO.eevPlanCodeTerm
		Where	DO.mapJobsID = @intJobsID
			And	DO.mapEmployersID = @intEmployersID
			And	DO.Division <> ADO.Division
			And	DO.ActionFlag = 'C'

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@@rowcount)
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Set AddType
		*************************************************************************/
		Set @varLogMsg = 'Set AddType'

		Update DO
			Set AddType = 'O'
		From DataOutEmpireeEnroll2 DO
		Where	DO.mapJobsID = @intJobsID
			And	DO.mapEmployersID = @intEmployersID
			And	DO.ActionFlag = 'N'

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@@rowcount)
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Remove Soft Spaces
		*************************************************************************/
		Set @varLogMsg = 'Remove Soft Spaces'


		Update DO
			Set eEnroll2Count = Replace (eEnroll2Count, Char(13), Char(32)), 
				Policy = Replace (Policy, Char(13), Char(32)), 
				Division = Replace (Division, Char(13), Char(32)), 
				MemberID = Replace (MemberID, Char(13), Char(32)), 
				Address1 = Replace (Address1, Char(13), Char(32)), 
				Address2 = Replace (Address2, Char(13), Char(32)), 
				City = Replace (City, Char(13), Char(32)), 
				State = Replace (State, Char(13), Char(32)), 
				Country = Replace (Country, Char(13), Char(32)), 
				PostalCode = Replace (PostalCode, Char(13), Char(32)), 
				PriDiv = Replace (PriDiv, Char(13), Char(32)), 
				DateOfHire = Replace (DateOfHire, Char(13), Char(32)), 
				TerminationDate = Replace (TerminationDate, Char(13), Char(32)), 
				TerminationReason = Replace (TerminationReason, Char(13), Char(32)), 
				NewMemberID = Replace (NewMemberID, Char(13), Char(32)), 
				FirstName = Replace (FirstName, Char(13), Char(32)), 
				MiddleName = Replace (MiddleName, Char(13), Char(32)), 
				LastName = Replace (LastName, Char(13), Char(32)), 
				Suffix = Replace (Suffix, Char(13), Char(32)), 
				Gender = Replace (Gender, Char(13), Char(32)), 
				DateOfBirth = Replace (DateOfBirth, Char(13), Char(32)), 
				SpouseFirstName = Replace (SpouseFirstName, Char(13), Char(32)), 
				SpouseMiddleName = Replace (SpouseMiddleName, Char(13), Char(32)), 
				SpouseLastName = Replace (SpouseLastName, Char(13), Char(32)), 
				SpouseSuffix = Replace (SpouseSuffix, Char(13), Char(32)), 
				SpouseGender = Replace (SpouseGender, Char(13), Char(32)), 
				SpouseDateOfBirth = Replace (SpouseDateOfBirth, Char(13), Char(32)), 
				SpouseSSN = Replace (SpouseSSN, Char(13), Char(32)), 
				SpouseEffectiveDate = Replace (SpouseEffectiveDate, Char(13), Char(32)), 
				SpouseTermDate = Replace (SpouseTermDate, Char(13), Char(32)), 
				Class = Replace (Class, Char(13), Char(32)), 
				SignatureDate = Replace (SignatureDate, Char(13), Char(32)), 
				EffectiveDate = Replace (EffectiveDate, Char(13), Char(32)), 
				AddType = Replace (AddType, Char(13), Char(32)), 
				eevBenefitIDTerm = Replace (eevBenefitIDTerm, Char(13), Char(32)), 
				eevPlanCodeTerm = Replace (eevPlanCodeTerm, Char(13), Char(32)), 
				BenefitQualifyingDate = Replace (BenefitQualifyingDate, Char(13), Char(32)), 
				BenefitSelection = Replace (BenefitSelection, Char(13), Char(32))
/*
				DentalDependentFirstName = Replace (DentalDependentFirstName, Char(13), Char(32)), 
				DentalDependentMiddleName = Replace (DentalDependentMiddleName, Char(13), Char(32)), 
				DentalDependentLastName = Replace (DentalDependentLastName, Char(13), Char(32)), 
				DentalDependentSuffix = Replace (DentalDependentSuffix, Char(13), Char(32)), 
				DentalDependentSsn = Replace (DentalDependentSsn, Char(13), Char(32)), 
				DentalDependentEffDate = Replace (DentalDependentEffDate, Char(13), Char(32)), 
				DentalDependentTermDate = Replace (DentalDependentTermDate, Char(13), Char(32)), 
				DentalDependentGender = Replace (DentalDependentGender, Char(13), Char(32)), 
				DentalDependentDob = Replace (DentalDependentDob, Char(13), Char(32)), 
				DentalDependentRelationship = Replace (DentalDependentRelationship, Char(13), Char(32)), 
				DentalDependentDisabledindicator = Replace (DentalDependentDisabledindicator, Char(13), Char(32))
*/
		From DataOutEmpireeEnroll2 DO
		Where	DO.mapJobsID = @intJobsID
			And	DO.mapEmployersID = @intEmployersID

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@@rowcount)
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Set Record Count
		*************************************************************************/
		Set @varLogMsg = 'Set Record Count' 


		Select @intRecordCount = COUNT(*)
		From DataOutEmpireeEnroll2
		Where	ErrorFlag Is Null
			And	ActionFlag IS NOT NULL
			And	mapJobsID = @intJobsID
			And	mapEmployersID = @intEmployersID

		Select @intMinRecordID = MIN(RecordID)
		From DataOutEmpireeEnroll2
		Where	ErrorFlag Is Null
			And	ActionFlag IS NOT NULL
			And	mapJobsID = @intJobsID
			And	mapEmployersID = @intEmployersID

		Update DO
		Set eEnroll2Count = @intRecordCount
		From DataOutEmpireeEnroll2 DO
		Where	RecordID = @intMinRecordID
			And	mapJobsID = @intJobsID
			And	mapEmployersID = @intEmployersID

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@@rowcount)
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Log the Changes if we are not running in Test Mode
		*************************************************************************/
		Set @varLogMsg = 'Log the Changes if we are not running in Test Mode'

		Exec sp_br_ArchiveDataOut	@intEmployersID,
									@intJobsID,
									@intTestMode,
									@intLogHistory = 1,
									@intLogErrorsToArchive = 1

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@@rowcount)
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

	End Try

	Begin Catch

		/*************************************************************************
		Log Error And	Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
		Select @varStoredProc = OBJECT_NAME(@@PROCID)		 
		-- Store the Error Message in the var 
		Select @varLogMsg = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar) 
		 
		--This will Raise the Error with the SP Name :: Error Message Set Above 
		Set @varLogMsg = @varStoredProc + ' :: ' + ISNULL(@varLogMsg,'') 
		 
		/************************************************************************* 
		Log Error and Conclude Job Logging to mapDataProcessorMonitor 
		*************************************************************************/ 
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varLogMsg
		 
		RaisError(@varLogMsg, 16, 1) 

	End Catch

End
Go

Exec DBA.StageToDBO
Go