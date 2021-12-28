Create Procedure stage.sp_CustomJobLogic_Zenefits_Rec_Report
						(
							@intClientID		as int,
							@intJobID			as int,
							@intSystemID		as int,
							@intJobRunLogID		as int,
							@intTestMode		as int,
							@intAuditMode		as int,
							@intTrackChanges	as int
						)


As
Begin

	/******************************************************************
	Purpose	:	This Proc will run job-specific logic for Merlin Zenefits Reconcilliation Report

	Inputs	:	ClientID
				JobID
				TestMode
				AuditMode
				TrackChanges
			
	Returns	:	None

	Authors	:	Sean Macklin	20-Jan-2017

	History	:	

	Notes	:		

	*******************************************************************/

	Declare	@intError				int
	Declare	@varMessage				varchar(255)
	Declare	@varSPName				varchar(50)

	Declare @varStoredProc			varchar(200)
	Declare @varLogMsg				varchar(500)
	Declare @vcRegValue				varchar(255)  
	Declare @RunDate				DateTime
	Declare	@sRunDate				VarChar(8)
	Declare	@iRunLogId				Int
	Declare @key					varchar(30)  
	Declare @RecCount				Int;

	/*
		Declare	@intClientID		int
		Declare	@intJobID			int
		Declare	@intJobRunLogID		int
		Declare	@intTestMode		int
		Declare	@intAuditMode		int
		Declare	@intTrackChanges	int

		Set 	@intClientID		= 10022
		SET		@intJobID 			= 4775
		SET		@intJobRunLogID		= -1
		SET		@intTestMode 		= 1
		SET		@intAuditMode		= 0
		SET		@intTrackChanges	= 0
	*/

	Begin Try

		Set @varStoredProc	= 'sp_CustomJobLogic_Zenefits_Rec_Report'	

		/******************************************************************
		 Load Employee Information
		*******************************************************************/	
		Set @varLogMsg = 'Load Employee Information'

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
			Field6,
			Field7,
			Field8,
			Field9,
			Field10,
			Field11,
			Field12,
			Field13,
			Field14,
			Field15,
			Field16,
			Field17,
			Field18,
			Field19,
			Field20,
			Field21,
			Field22,
			Field23,
			Field24,
			Field25,
			Field26,
			Field27,
			Field28,
			Field29,
			Field30,
			Field31,
			Field32,
			Field33,
			Field34,
			Field35,
			Field36,
			Field37,
			Field38,
			Field39,
			Field40,
			Field41,
			Field42,
			Field43)
		Select Distinct
			@intJobID,																											-- mapJobID
			@intJobRunLogID,																									-- mapJobRunLogID
			0,																													-- mapDirectionFlag
			@intSystemID,																										-- mapSystemID
			@intClientID,																										-- mapClientID
			'DT',																												-- mapRecordType
			NULL,																												-- mapActionCode
			NULL,																												-- mapErrorCode
			IsNull (RTrim (MD.GroupName1),'') + ' ' + IsNull (RTrim (MD.GroupName2),'') + IsNull (MD.GroupNumber,'') + IsNull (MD.DivisionNumber,'') As KeyField1,
			MD.MemberID As KeyField2,
			'EE' + '-' + IsNull (MD.MemberFullName,'') As KeyField3,
			MD.Broker As 'Broker ID',
			IsNull (RTrim (MD.GroupName1),'') + ' ' + IsNull (RTrim (MD.GroupName2),'') As 'Group Name',
			MD.GroupNumber As 'Group ID',
			MD.GroupStatus As 'Group Status',
			Convert (Varchar, BenefitEffectiveDate,101) As 'Group Benefit Effective Date',
			Convert (Varchar, GroupOriginalEffectiveDate,101) As 'Group Original Effective Date',
			Convert (Varchar, LastPaidDate,101) As 'Last Paid Date',
			Month (MD.GroupPaidThroughDate) As 'Paid Through Month',
			Convert (Varchar, GroupRenewalDate,101) As 'Renewal Date',
			MD.GroupStreetAddress1 As 'Group Address1',
			MD.GroupStreetAddress2 As 'Group Address2',
			MD.GroupStreetAddress3 As 'Group Address3',
			MD.GroupCity As 'Group City',
			MD.GroupState As 'Group State',
			MD.GroupZip As 'Group Zip',
			MD.GroupCountry As 'Group Country',
			MD.GroupPhoneNumber As 'Group Phone',
			MD.GroupContact As 'Group Contact Person',
			MD.GroupContactTitle As 'Group Contact Title',
			MD.GroupContactPhoneNumber As 'Group Contact Phone',
			IsNull (RTrim (MD.GroupDivisionName1),'') + ' ' + IsNull (RTrim (MD.GroupDivisionName2),'') + ' ' + IsNull (RTrim (MD.GroupDivisionName3),'') As 'Division Name',
			MD.DivisionNumber As 'Division Number',
			Convert (Varchar, MD.DivisionPaidDate,101) As 'Division Paid Date',
			Convert (Varchar, MD.DivisionLastBilledDueDate,101) As 'Division Last Billed Due Date',
			Convert (Varchar, MD.DivisionLastBilledEndDate,101) As 'Division Last Billed End Date',
			Month (MD.DivisionLastBilledEndDate) As 'Month the Division is paid through',
			Convert (Varchar, Coalesce (MD.DivisionOriginalEffectiveDate,MD.DivisionInforceEffectiveDate,MD.DivisionEffectiveDate,MD.DivisionEffectiveDivDate),101) As 'Division Effective Date',
			Case MD.DivisionBillFrequency 
				When 1 Then 'Yearly'
				When 4 Then 'Quarterly'
				When 6 Then 'Semi-Annually'
				When 12 Then 'Monthly'
				When 24 Then 'Bi-Monthly'
				When 26 Then 'Bi-Weekly'
				When 52 Then 'Weekly'
			End As 'Division Bill Frequency',
			MD.MemberID As 'Member ID',
			'EE' As 'Type',
			MD.MemberStatus As 'Status',
			Convert (Varchar, MD.TerminationDate,101) As 'Termination Date',
			MD.MemberFullName As 'Member Name',
			MD.MemberGender As 'Gender',
			Convert (Varchar, MD.MemberDateOfBirth,101) As 'DOB',
			MD.MemberStreetAddressLine1 As 'Address1',
			MD.MemberStreetAddressLine2 As 'Address2',
			MD.MemberCity As 'City',
			MD.MemberState As 'State',
			MD.MemberZip As 'Zip',
			MD.MemberPhoneNumber As 'Phone',	MD.MemberSalary As 'Salary',
			MD.SalaryFrequency As 'Salary Type'
		From MerlinDataLoad MD
		Where	MD.mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		 Load Dependent Information
		*******************************************************************/	
		Set @varLogMsg = 'Load Dependent Information'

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
			Field6,
			Field7,
			Field8,
			Field9,
			Field10,
			Field11,
			Field12,
			Field13,
			Field14,
			Field15,
			Field16,
			Field17,
			Field18,
			Field19,
			Field20,
			Field21,
			Field22,
			Field23,
			Field24,
			Field25,
			Field26,
			Field27,
			Field28,
			Field29,
			Field30,
			Field31,
			Field32,
			Field33,
			Field34,
			Field35,
			Field36,
			Field37,
			Field38,
			Field39,
			Field40,
			Field41,
			Field42,
			Field43)
		Select Distinct
			@intJobID,																											-- mapJobID
			@intJobRunLogID,																									-- mapJobRunLogID
			0,																													-- mapDirectionFlag
			@intSystemID,																										-- mapSystemID
			@intClientID,																										-- mapClientID
			'DT',																												-- mapRecordType
			NULL,																												-- mapActionCode
			NULL,																												-- mapErrorCode
			IsNull (RTrim (MD.GroupName1),'') + ' ' + IsNull (RTrim (MD.GroupName2),'') + IsNull (MD.GroupNumber,'') + IsNull (MD.DivisionNumber,'') As KeyField1,
			MD.MemberID As KeyField2,
			MD.DependentRelationship + '-' + IsNull (MD.DependentName,'') As KeyField3,
			MD.Broker As 'Broker ID',
			IsNull (RTrim (MD.GroupName1),'') + ' ' + IsNull (RTrim (MD.GroupName2),'') As 'Group Name',
			MD.GroupNumber As 'Group ID', MD.GroupStatus As 'Group Status',
			Convert (Varchar, BenefitEffectiveDate,101) As 'Group Benefit Effective Date',
			Convert (Varchar, GroupOriginalEffectiveDate,101) As 'Group Original Effective Date',
			Convert (Varchar, LastPaidDate,101) As 'Last Paid Date',
			Month (MD.GroupPaidThroughDate) As 'Paid Through Month',
			Convert (Varchar, GroupRenewalDate,101) As 'Renewal Date',
			MD.GroupStreetAddress1 As 'Group Address1',
			MD.GroupStreetAddress2 As 'Group Address2',
			MD.GroupStreetAddress3 As 'Group Address3',
			MD.GroupCity As 'Group City',
			MD.GroupState As 'Group State',
			MD.GroupZip As 'Group Zip',
			MD.GroupCountry As 'Group Country',
			MD.GroupPhoneNumber As 'Group Phone',
			MD.GroupContact As 'Group Contact Person',
			MD.GroupContactTitle As 'Group Contact Title',
			MD.GroupContactPhoneNumber As 'Group Contact Phone',
			IsNull (RTrim (MD.GroupDivisionName1),'') + ' ' + IsNull (RTrim (MD.GroupDivisionName2),'') + ' ' + IsNull (RTrim (MD.GroupDivisionName3),'') As 'Division Name',
			MD.DivisionNumber As 'Division Number',
			Convert (Varchar, MD.DivisionPaidDate,101) As 'Division Paid Date',
			Convert (Varchar, MD.DivisionLastBilledDueDate,101) As 'Division Last Billed Due Date',
			Convert (Varchar, MD.DivisionLastBilledEndDate,101) As 'Division Last Billed End Date',
			Month (MD.DivisionLastBilledEndDate) As 'Month the Division is paid through',
			Convert (Varchar, Coalesce (MD.DivisionOriginalEffectiveDate,MD.DivisionInforceEffectiveDate,MD.DivisionEffectiveDate,MD.DivisionEffectiveDivDate),101) As 'Division Effective Date',
			MD.DivisionBillFrequency As 'Division Bill Frequency',
			MD.MemberID As 'Member ID',
			MD.DependentRelationship As 'Type',
			MD.DependentStatus As 'Status',
			Null As 'Termination Date',
			MD.DependentName As 'Member Name',
			MD.DependentGender As 'Gender',
			Convert (Varchar, MD.DependentDateOfBirth,101) As 'DOB',
			Null As 'Address1',
			Null  As 'Address2',
			Null  As 'City',
			Null  As 'State',
			Null  As 'Zip',
			Null  As 'Phone',	Null  As 'Salary',
			Null  As 'Salary Type'
		From MerlinDataLoad MD
		Where	MD.mapJobID = @intJobID
			And MD.DependentStatus Is Not Null

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		 Load Member Products
		*******************************************************************/	
		Set @varLogMsg = 'Load Member Products'

		Select Distinct
			MD.GroupNumber,
			MD.MemberId,
			MD.ProductType,
			MD.ProductName,
			MD.MemberPremium,
			MD.EmployeeVolume,
			MD.MemberEffectiveDate,
			MD.CoverageTerminationDate,
			MD.FamilyIndicator
		Into #TmpMemProducts
		From MerlinDataLoad MD
		Where	mapjobid = 4775
			And MD.ProductType Is Not Null
			And MD.DependentRelationship Is Null

		Select Distinct
			Rank() Over (Partition By MD.GroupNumber, MD.MemberId Order By MD.ProductType, MD.ProductName) As SortOrder,
			MD.GroupNumber,
			MD.MemberId,
			MD.ProductType,
			MD.ProductName,
			MD.MemberPremium,
			MD.EmployeeVolume,
			MD.MemberEffectiveDate,
			MD.CoverageTerminationDate,
			MD.FamilyIndicator
		Into #TmpMemberProducts
		From #TmpMemProducts MD

		Update DO
			Set	Field44 = MP1.ProductType,
				Field45 = MP1.ProductName,
				Field46 = MP1.MemberPremium,
				Field47 = MP1.EmployeeVolume,
				Field48 = Convert (VarChar, MP1.MemberEffectiveDate,101),
				Field49 = Convert (VarChar, MP1.CoverageTerminationDate,101),
				Field50 = MP1.FamilyIndicator,
				Field52 = MP2.ProductType,
				Field53 = MP2.ProductName,
				Field54 = MP2.MemberPremium,
				Field55 = MP2.EmployeeVolume,
				Field56 = Convert (VarChar, MP2.MemberEffectiveDate,101),
				Field57 = Convert (VarChar, MP2.CoverageTerminationDate,101),
				Field58 = MP2.FamilyIndicator,
				Field60 = MP3.ProductType,
				Field61 = MP3.ProductName,
				Field62 = MP3.MemberPremium,
				Field63 = MP3.EmployeeVolume,
				Field64 = Convert (VarChar, MP3.MemberEffectiveDate,101),
				Field65 = Convert (VarChar, MP3.CoverageTerminationDate,101),
				Field66 = MP3.FamilyIndicator,
				Field68 = MP4.ProductType,
				Field69 = MP4.ProductName,
				Field70 = MP4.MemberPremium,
				Field71 = MP4.EmployeeVolume,
				Field72 = Convert (VarChar, MP4.MemberEffectiveDate,101),
				Field73 = Convert (VarChar, MP4.CoverageTerminationDate,101),
				Field74 = MP4.FamilyIndicator,
				Field76 = MP5.ProductType,
				Field77 = MP5.ProductName,
				Field78 = MP5.MemberPremium,
				Field79 = MP5.EmployeeVolume,
				Field80 = Convert (VarChar, MP5.MemberEffectiveDate,101),
				Field81 = Convert (VarChar, MP5.CoverageTerminationDate,101),
				Field82 = MP5.FamilyIndicator,
				Field84 = MP6.ProductType,
				Field85 = MP6.ProductName,
				Field86 = MP6.MemberPremium,
				Field87 = MP6.EmployeeVolume,
				Field88 = Convert (VarChar, MP6.MemberEffectiveDate,101),
				Field89 = Convert (VarChar, MP6.CoverageTerminationDate,101),
				Field90 = MP6.FamilyIndicator,
				Field92 = MP7.ProductType,
				Field93 = MP7.ProductName,
				Field94 = MP7.MemberPremium,
				Field95 = MP7.EmployeeVolume,
				Field96 = Convert (VarChar, MP7.MemberEffectiveDate,101),
				Field97 = Convert (VarChar, MP7.CoverageTerminationDate,101),
				Field98 = MP7.FamilyIndicator,
				Field100 = MP8.ProductType,
				Field101 = MP8.ProductName,
				Field102 = MP8.MemberPremium,
				Field103 = MP8.EmployeeVolume,
				Field104 = Convert (VarChar, MP8.MemberEffectiveDate,101),
				Field105 = Convert (VarChar, MP8.CoverageTerminationDate,101),
				Field106 = MP8.FamilyIndicator,
				Field108 = MP9.ProductType,
				Field109 = MP9.ProductName,
				Field110 = MP9.MemberPremium,
				Field111 = MP9.EmployeeVolume,
				Field112 = Convert (VarChar, MP9.MemberEffectiveDate,101),
				Field113 = Convert (VarChar, MP9.CoverageTerminationDate,101),
				Field114 = MP9.FamilyIndicator,
				Field116 = MP10.ProductType,
				Field117 = MP10.ProductName,
				Field118 = MP10.MemberPremium,
				Field119 = MP10.EmployeeVolume,
				Field120 = Convert (VarChar, MP10.MemberEffectiveDate,101),
				Field121 = Convert (VarChar, MP10.CoverageTerminationDate,101),
				Field122 = MP10.FamilyIndicator
		From DataIOGeneric_200 DO
		Left Join #TmpMemberProducts MP1
			On	MP1.MemberID = DO.Field29
			And	MP1.GroupNumber = DO.Field3
			And	MP1.SortOrder = 1
		Left Join #TmpMemberProducts MP2
			On	MP2.MemberID = DO.Field29
			And	MP2.GroupNumber = DO.Field3
			And	MP2.SortOrder = 2
		Left Join #TmpMemberProducts MP3
			On	MP3.MemberID = DO.Field29
			And	MP3.GroupNumber = DO.Field3
			And	MP3.SortOrder = 3
		Left Join #TmpMemberProducts MP4
			On	MP4.MemberID = DO.Field29
			And	MP4.GroupNumber = DO.Field3
			And	MP4.SortOrder = 4
		Left Join #TmpMemberProducts MP5
			On	MP5.MemberID = DO.Field29
			And	MP5.GroupNumber = DO.Field3
			And	MP5.SortOrder = 5
		Left Join #TmpMemberProducts MP6
			On	MP6.MemberID = DO.Field29
			And	MP6.GroupNumber = DO.Field3
			And	MP6.SortOrder = 6
		Left Join #TmpMemberProducts MP7
			On	MP7.MemberID = DO.Field29
			And	MP7.GroupNumber = DO.Field3
			And	MP7.SortOrder = 7
		Left Join #TmpMemberProducts MP8
			On	MP8.MemberID = DO.Field29
			And	MP8.GroupNumber = DO.Field3
			And	MP8.SortOrder = 8
		Left Join #TmpMemberProducts MP9
			On	MP9.MemberID = DO.Field29
			And	MP9.GroupNumber = DO.Field3
			And	MP9.SortOrder = 9
		Left Join #TmpMemberProducts MP10
			On	MP10.MemberID = DO.Field29
			And	MP10.GroupNumber = DO.Field3
			And	MP10.SortOrder = 10
		Where DO.mapJobID = @intJobID
			And DO.Field30 = 'EE'

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		 Load Dependent Products
		*******************************************************************/	
		Set @varLogMsg = 'Load Dependent Products'

		Select Distinct
			MD.MemberId,
			MD.GroupNumber, 
			MD.DependentName,
			MD.DependentRelationship,
			MD.ProductType,
			MD.ProductName,
			MD.DependentPremium,
			MD.DependentVolume,
			MD.DependentEffectiveDate,
			MD.DependentTerminationDate,
			MD.FamilyIndicator,
			MD.ChildDependentInformationStatus
		Into #TmpDepProducts
		From MerlinDataLoad MD
		Where	mapjobid = @intJobID
			And	MD.ProductType Is Not Null
			And MD.DependentName Is Not Null
			And	MD.ProductType Is Not Null

		Select Distinct
			Rank() Over (Partition By MD.GroupNumber, MD.MemberId, MD.DependentRelationship, MD.DependentName Order By MD.ProductType, MD.ProductName) As SortOrder,
			MD.MemberId,
			MD.GroupNumber, 
			MD.DependentName,
			MD.DependentRelationship,
			MD.ProductType,
			MD.ProductName,
			MD.DependentPremium,
			MD.DependentVolume,
			MD.DependentEffectiveDate,
			MD.DependentTerminationDate,
			MD.FamilyIndicator,
			MD.ChildDependentInformationStatus
		Into #TmpDependentProducts
		From #TmpDepProducts MD

		Update DO
			Set	Field44 = DP1.ProductType,
				Field45 = DP1.ProductName,
				Field46 = DP1.DependentPremium,
				Field47 = DP1.DependentVolume,
				Field48 = Convert (VarChar, DP1.DependentEffectiveDate,101),
				Field49 = Convert (VarChar, DP1.DependentTerminationDate,101),
				Field50 = DP1.FamilyIndicator,
				Field51 = DP1.ChildDependentInformationStatus,
				Field52 = DP2.ProductType,
				Field53 = DP2.ProductName,
				Field54 = DP2.DependentPremium,
				Field55 = DP2.DependentVolume,
				Field56 = Convert (VarChar, DP2.DependentEffectiveDate,101),
				Field57 = Convert (VarChar, DP2.DependentTerminationDate,101),
				Field58 = DP2.FamilyIndicator,
				Field59 = DP2.ChildDependentInformationStatus,
				Field60 = DP3.ProductType,
				Field61 = DP3.ProductName,
				Field62 = DP3.DependentPremium,
				Field63 = DP3.DependentVolume,
				Field64 = Convert (VarChar, DP3.DependentEffectiveDate,101),
				Field65 = Convert (VarChar, DP3.DependentTerminationDate,101),
				Field66 = DP3.FamilyIndicator,
				Field67 = DP3.ChildDependentInformationStatus,
				Field68 = DP4.ProductType,
				Field69 = DP4.ProductName,
				Field70 = DP4.DependentPremium,
				Field71 = DP4.DependentVolume,
				Field72 = Convert (VarChar, DP4.DependentEffectiveDate,101),
				Field73 = Convert (VarChar, DP4.DependentTerminationDate,101),
				Field74 = DP4.FamilyIndicator,
				Field75 = DP4.ChildDependentInformationStatus,
				Field76 = DP5.ProductType,
				Field77 = DP5.ProductName,
				Field78 = DP5.DependentPremium,
				Field79 = DP5.DependentVolume,
				Field80 = Convert (VarChar, DP5.DependentEffectiveDate,101),
				Field81 = Convert (VarChar, DP5.DependentTerminationDate,101),
				Field82 = DP5.FamilyIndicator,
				Field83 = DP5.ChildDependentInformationStatus,
				Field84 = DP6.ProductType,
				Field85 = DP6.ProductName,
				Field86 = DP6.DependentPremium,
				Field87 = DP6.DependentVolume,
				Field88 = Convert (VarChar, DP6.DependentEffectiveDate,101),
				Field89 = Convert (VarChar, DP6.DependentTerminationDate,101),
				Field90 = DP6.FamilyIndicator,
				Field91 = DP6.ChildDependentInformationStatus,
				Field92 = DP7.ProductType,
				Field93 = DP7.ProductName,
				Field94 = DP7.DependentPremium,
				Field95 = DP7.DependentVolume,
				Field96 = Convert (VarChar, DP7.DependentEffectiveDate,101),
				Field97 = Convert (VarChar, DP7.DependentTerminationDate,101),
				Field98 = DP7.FamilyIndicator,
				Field99 = DP7.ChildDependentInformationStatus,
				Field100 = DP8.ProductType,
				Field101 = DP8.ProductName,
				Field102 = DP8.DependentPremium,
				Field103 = DP8.DependentVolume,
				Field104 = Convert (VarChar, DP8.DependentEffectiveDate,101),
				Field105 = Convert (VarChar, DP8.DependentTerminationDate,101),
				Field106 = DP8.FamilyIndicator,
				Field107 = DP8.ChildDependentInformationStatus,
				Field108 = DP9.ProductType,
				Field109 = DP9.ProductName,
				Field110 = DP9.DependentPremium,
				Field111 = DP9.DependentVolume,
				Field112 = Convert (VarChar, DP9.DependentEffectiveDate,101),
				Field113 = Convert (VarChar, DP9.DependentTerminationDate,101),
				Field114 = DP9.FamilyIndicator,
				Field115 = DP9.ChildDependentInformationStatus,
				Field116 = DP10.ProductType,
				Field117 = DP10.ProductName,
				Field118 = DP10.DependentPremium,
				Field119 = DP10.DependentVolume,
				Field120 = Convert (VarChar, DP10.DependentEffectiveDate,101),
				Field121 = Convert (VarChar, DP10.DependentTerminationDate,101),
				Field122 = DP10.FamilyIndicator,
				Field123 = DP10.ChildDependentInformationStatus
		From DataIOGeneric_200 DO
		Left Join #TmpDependentProducts DP1
			On	DP1.MemberID = DO.Field29
			And	DP1.GroupNumber = DO.Field3
			And	DP1.DependentName = DO.Field33
			And DP1.DependentRelationship = DO.Field30
			And	DP1.SortOrder = 1
		Left Join #TmpDependentProducts DP2
			On	DP2.MemberID = DO.Field29
			And	DP2.GroupNumber = DO.Field3
			And	DP2.DependentName = DO.Field33
			And DP2.DependentRelationship = DO.Field30
			And	DP2.SortOrder = 2
		Left Join #TmpDependentProducts DP3
			On	DP3.MemberID = DO.Field29
			And	DP3.DependentName = DO.Field33
			And	DP3.GroupNumber = DO.Field3
			And DP3.DependentRelationship = DO.Field30
			And	DP3.SortOrder = 3
		Left Join #TmpDependentProducts DP4
			On	DP4.MemberID = DO.Field29
			And	DP4.DependentName = DO.Field33
			And	DP4.GroupNumber = DO.Field3
			And DP4.DependentRelationship = DO.Field30
			And	DP4.SortOrder = 4
		Left Join #TmpDependentProducts DP5
			On	DP5.MemberID = DO.Field29
			And	DP5.DependentName = DO.Field33
			And	DP5.GroupNumber = DO.Field3
			And DP5.DependentRelationship = DO.Field30
			And	DP5.SortOrder = 5
		Left Join #TmpDependentProducts DP6
			On	DP6.MemberID = DO.Field29
			And	DP6.DependentName = DO.Field33
			And	DP6.GroupNumber = DO.Field3
			And DP6.DependentRelationship = DO.Field30
			And	DP6.SortOrder = 6
		Left Join #TmpDependentProducts DP7
			On	DP7.MemberID = DO.Field29
			And	DP7.DependentName = DO.Field33
			And	DP7.GroupNumber = DO.Field3
			And DP7.DependentRelationship = DO.Field30
			And	DP7.SortOrder = 7
		Left Join #TmpDependentProducts DP8
			On	DP8.MemberID = DO.Field29
			And	DP8.DependentName = DO.Field33
			And	DP8.GroupNumber = DO.Field3
			And DP8.DependentRelationship = DO.Field30
			And	DP8.SortOrder = 8
		Left Join #TmpDependentProducts DP9
			On	DP9.MemberID = DO.Field29
			And	DP9.DependentName = DO.Field33
			And	DP9.GroupNumber = DO.Field3
			And DP9.DependentRelationship = DO.Field30
			And	DP9.SortOrder = 9
		Left Join #TmpDependentProducts DP10
			On	DP10.MemberID = DO.Field29
			And	DP10.GroupNumber = DO.Field3
			And	DP10.DependentName = DO.Field33
			And DP10.DependentRelationship = DO.Field30
			And	DP10.SortOrder = 10
		Where DO.mapJobID = @intJobID
			And DO.Field30 <> 'EE'

		Update DO
			Set	Field50 = Case When Field50 = 'C' Then 'EMP' End,
				Field58 = Case When Field58 = 'C' Then 'EMP' End,
				Field66 = Case When Field66 = 'C' Then 'EMP' End,
				Field74 = Case When Field74 = 'C' Then 'EMP' End,
				Field82 = Case When Field82 = 'C' Then 'EMP' End,
				Field90 = Case When Field90 = 'C' Then 'EMP' End,
				Field98 = Case When Field98 = 'C' Then 'EMP' End,
				Field106 = Case When Field106 = 'C' Then 'EMP' End,
				Field114 = Case When Field114 = 'C' Then 'EMP' End,
				Field122 = Case When Field122 = 'C' Then 'EMP' End
		From DataIOGeneric_200 DO
		Where DO.mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		 Clear Group Division Data If not first row
		*******************************************************************/	
		Set @varLogMsg = 'Clear Group Division Data If not first row'

		Update MD
			Set Field200 = DO.SortOrder
		From DataIOGeneric_200 MD
		Inner Join (Select
						DO2.KeyField1,
						DO2.KeyField2,
						DO2.KeyField3,
						Row_Number() Over (Partition By Field2,Field3,Field22 Order By Field29) As SortOrder
					From DataIOGeneric_200 DO2
					Where DO2.mapjobid = @intJobID) DO
				On	DO.KeyField1 = MD.KeyField1
				And	DO.KeyField2 = MD.KeyField2
				And DO.KeyField3 = MD.KeyField3
		Where mapjobid = @intJobID

		Update DO
			Set Field1 = '',
			Field2 = '',
			Field3 = '',
			Field4 = '',
			Field5 = '',
			Field6 = '',
			Field7 = '',
			Field8 = '',
			Field9 = '',
			Field10 = '',
			Field11 = '',
			Field12 = '',
			Field13 = '',
			Field14 = '',
			Field15 = '',
			Field16 = '',
			Field17 = '',
			Field18 = '',
			Field19 = '',
			Field20 = '',
			Field21 = '',
			Field22 = '',
			Field23 = '',
			Field24 = '',
			Field25 = '',
			Field26 = '',
			Field27 = '',
			Field28 = ''
		From DataIOGeneric_200 DO
		Where DO.mapJobID = @intJobID
			And Field200 <> 1

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		 Remove Commas in Fields
		*******************************************************************/	
		Set @varLogMsg = 'Remove Commas in Fields'

		Update DO
			Set Field2 = Replace (Field2,',',' '),
			Field10 = Replace (Field10,',',' '),
			Field11 = Replace (Field11,',',' '),
			Field12 = Replace (Field12,',',' '),
			Field13 = Replace (Field13,',',' '),
			Field18 = Replace (Field18,',',' '),
			Field19 = Replace (Field19,',',' '),
			Field21 = Replace (Field21,',',' '),
			Field33 = Replace (Field33,',',' '),
			Field36 = Replace (Field36,',',' '),
			Field37 = Replace (Field37,',',' '),
			Field38 = Replace (Field38,',',' ')
		From DataIOGeneric_200 DO
		Where DO.mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		 Hide Blank Product Groups
		*******************************************************************/	
		Set @varLogMsg = 'Hide Blank Product Groups'

		Select 
			Max (Field44) As PG1,
			Max (Field52) As PG2,
			Max (Field60) As PG3,
			Max (Field68) As PG4,
			Max (Field76) As PG5,
			Max (Field84) As PG6,
			Max (Field92) As PG7,
			Max (Field100) As PG8,
			Max (Field108) As PG9,
			Max (Field116) As PG10
		Into #TmpReport
		From DataIOGeneric_200 DO
		Where DO.mapJobID = @intJobID

		Update FF
			Set FF.FileActive = Case 
									When FieldOrder >= 44 And FieldOrder <= 51 And T.PG1 Is Null Then 0
									When FieldOrder >= 44 And FieldOrder <= 51 And T.PG1 Is Not Null Then 1
									When FieldOrder >= 52 And FieldOrder <= 59 And T.PG2 Is Null Then 0
									When FieldOrder >= 52 And FieldOrder <= 59 And T.PG2 Is Not Null Then 1
									When FieldOrder >= 60 And FieldOrder <= 67 And T.PG3 Is Null Then 0
									When FieldOrder >= 60 And FieldOrder <= 67 And T.PG3 Is Not Null Then 1
									When FieldOrder >= 68 And FieldOrder <= 75 And T.PG4 Is Null Then 0
									When FieldOrder >= 68 And FieldOrder <= 75 And T.PG4 Is Not Null Then 1
									When FieldOrder >= 76 And FieldOrder <= 83 And T.PG5 Is Null Then 0
									When FieldOrder >= 76 And FieldOrder <= 83 And T.PG5 Is Not Null Then 1
									When FieldOrder >= 84 And FieldOrder <= 91 And T.PG6 Is Null Then 0
									When FieldOrder >= 84 And FieldOrder <= 91 And T.PG6 Is Not Null Then 1
									When FieldOrder >= 92 And FieldOrder <= 99 And T.PG7 Is Null Then 0
									When FieldOrder >= 92 And FieldOrder <= 99 And T.PG7 Is Not Null Then 1
									When FieldOrder >= 100 And FieldOrder <= 107 And T.PG8 Is Null Then 0
									When FieldOrder >= 100 And FieldOrder <= 107 And T.PG8 Is Not Null Then 1
									When FieldOrder >= 108 And FieldOrder <= 115 And T.PG9 Is Null Then 0
									When FieldOrder >= 108 And FieldOrder <= 115 And T.PG9 Is Not Null Then 1
									When FieldOrder >= 116 And FieldOrder <= 123 And T.PG10 Is Null Then 0
									When FieldOrder >= 116 And FieldOrder <= 123 And T.PG10 Is Not Null Then 1
								End
		From #TmpReport T
		Inner Join mapFileCreator FC
		On FC.mapJobsId = @intJobID
		Inner Join mapFieldFormats FF
		On FC.mapFileFormatsId = Ff.mapFileFormatsId 
		Where FF.FieldOrder >= 44

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	End Try

	Begin Catch
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)  
		 
		 -- Store the Error Message in the var 
		 Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar) 
		 
		 --This will Raise the Error with the SP Name :: Error Message Set Above 
		 Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'') 
		 
		 /************************************************************************* 
		 Log Error and Conclude Job Logging to mapDataProcessorMonitor 
		 *************************************************************************/ 
		 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0,0 
		 
		 RaisError(@varMessage, 16, 1) 
	End Catch

End