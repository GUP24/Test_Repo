Create Procedure stage.sp_TCS_JobLogic_NationalOilwell_LTD (
							@intClientID	  	as int,
							@intJobID    		as int,
							@intSystemID		as int,
							@intJobRunLogID		as int,
							@intTestMode  		as int,
							@intAuditMode  		as int,
							@intTrackChanges	as int)
As Begin

/******************************************************************
Purpose :	This Proc will run job-specific logic for the All Financial SI STD Payroll

Inputs  :   ClientID
			JobID
			TestMode
			AuditMode
			TrackChanges

Returns :   None

Authors	:	Sean Macklin	09-08-2013

History:	Sean Macklin	06-June-2014	QC# 193103
			Added logic to create Control File data.

Notes:

*******************************************************************/
	Declare	@intError				int
	Declare	@varMessage				varchar(255)
	Declare	@varSPName				varchar(50)

	Declare @varStoredProc			varchar(200)
	Declare @varLogMsg				varchar(500)
	Declare @vcRegValue				varchar(255)  
	Declare @RunDate				DateTime
	Declare	@sRunDate				VarChar(11)
	Declare	@iRunLogId				Int
	Declare @RecCount				Int

	/*
		Declare	@intClientID		int
		Declare	@intJobID			int
		Declare	@intJobRunLogID		int
		Declare	@intTestMode		int
		Declare	@intAuditMode		int
		Declare	@intTrackChanges	int

		Set 	@intClientID		= 22043
		SET		@intJobID 			= 2678
		SET		@intJobRunLogID		= -1
		SET		@intTestMode 		= 1
		SET		@intAuditMode		= 0
		SET		@intTrackChanges	= 0
	*/

	Begin Try

		Set @varStoredProc	= OBJECT_NAME(@@PROCID)

		/******************************************************************
		  Set Run Date
		*******************************************************************/	
		Set @varLogMsg = 'Set Run Date'	

		Exec sp_mapGetDBRegValue @intClientID, 
								@intJobID, 
								'JobRunDate',
								@vcRegValue OUTPUT
									
		If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0)
		Begin
			Set @runDate = GetDate()
		End
		Else
		Begin
			Set @runDate = Convert (DateTime, @vcRegValue)
		End

		Set @sRunDate = Convert (VarChar,@RunDate,106) 
		Set @vcRegValue = NULL

		Set @varLogMsg = @varLogMsg + ' - ' + @sRunDate
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		  Set RestoreArchiveFromLoadLogID
		*******************************************************************/	
		Set @varLogMsg = 'Set RestoreArchiveFromLoadLogID'

		Exec sp_mapGetDBRegValue @intClientID,
								@intJobID,
								'RestoreArchiveFromLoadLogID',
								@vcRegValue Output
									
		If (@vcRegValue Is Null or isNumeric(@vcRegValue) = 0)
		Begin
			Set @iRunLogId = -1
		End
		Else
		Begin
			Set @iRunLogId = Convert (int, @vcRegValue)
		End

		Set @vcRegValue = NULL

		Set @varLogMsg = @varLogMsg + ' - ' + convert(varchar,@iRunLogId)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Load Archive History
		*******************************************************************/	
		Set @varLogMsg = 'Load Archive History'	

		Delete
		From ArchiveDataIOGeneric_200
		Where	mapJobId = @intJobID
			And	mapDirectionFlag = 0

		Insert Into ArchiveDataIOGeneric_200 
		Select * 
		From ArchiveDataIOGeneric_200History 
		Where	mapJobId = @intJobID
			And	mapDirectionFlag=0 
			And maparchivebeginlogid <= @iRunLogId
			And maparchiveendlogid >= @iRunLogId

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
		/******************************************************************  
		  Header Record Mapping  
		*******************************************************************/  
		Set @varLogMsg = 'Header Record Mapping'   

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
			Field5)
		Select Distinct
			@intJobID,														-- mapJobID  
			@intJobRunLogID,												-- mapJobRunLogID  
			0,																-- mapDirectionFlag  
			@intSystemID,													-- mapSystemID  
			@intClientID,													-- mapClientID  
			'HD',															-- mapRecordType  
			NULL,															-- mapActionCode  
			NULL,															-- mapErrorCode  
			'H',															-- KeyField1  
			'H',															-- KeyField2  
			'H',															-- KeyField3
			'H',															-- Record Type',
			Convert (Varchar,@RunDate,101),									-- File Creation Date',
			'National Oilwell Varco',										-- Client Name',
			'D',															-- Partner Indicator',
			'MetLife Coordinated Waiver of Premium File'					-- File Description',

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		 Write Detail Records
		*******************************************************************/
		Set @varLogMsg = 'Write Detail Records'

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
			Field43,
			Field44,
			Field45,
			Field46,
			Field47,
			Field48,
			Field49,
			Field50,
			Field51,
			Field52,
			Field53,
			Field54,
			Field55,
			Field56,
			Field57,
			Field58,
			Field59,
			Field60,
			Field61,
			Field62,
			Field63,
			Field64,
			Field65,
			Field66,
			Field67,
			Field68,
			Field69,			
			Field70,			
			Field71,			
			Field72,			
			Field73,			
			Field74,			
			Field75,			
			Field76,			
			Field77,			
			Field78,
			Field79)
		Select Distinct
			@intJobID,																															-- mapJobID
			@intJobRunLogID,																													-- mapJobRunLogID
			0,																																	-- mapDirectionFlag
			@intSystemID,																														-- mapSystemID
			@intClientID,																														-- mapClientID
			'DT',																																-- mapRecordType
			Case When H.KeyField1 Is Null Then 'N' End,																							-- mapActionCode
			Null,																																-- mapErrorCode
			C.ClaimId,																															-- KeyField1
			C.ClaimId,																															-- KeyField2
			C.ClaimId,																															-- KeyField3
			'D',																																-- Record Type
			'00000147655',																														-- Customer Number
			'National Oilwell Varco',																											-- Customer Name
			Right ('0000000000' + IA.PolicyID,10),																								-- Group
			Right ('0000' + IA.DivisionID,4),																									-- Sub Code
			PD.FirstDivisionName + ' ' + PD.SecondDivisionName,																					-- Sub Name  (Division Name)
			'000001',																															-- Loc Code
			'default',																															-- Location Name
			Replace (ME.SSN,'-',''),																											-- Social Security Number
			Me.NameLast,																														-- Employees Last Name
			Me.NameFirst,																														-- Employee First Name
			Me.NameMiddle,																														-- Employee Middle Initial
			C.ClaimId,																															-- Employee Id
			Convert (Varchar,ME.BirthDate,101),																									-- Date of Birth
			Convert (Varchar,CI.EmployeeHireDate,101) As HireDate,																				-- Date of Hire
			ME.Address1,																														-- Employee Street Address 1
			ME.Address2,																														-- Employee Street Address 2
			ME.City,																															-- Employee Residence City
			ME.State,																															-- Employee Residence State
			IsNull (ME.Country,'USA'),																											-- Employee Residence Country
			ME.Zip,																																-- Employee Residence Zipcode
			ME.HomePhone,																														-- Employees Phone Number
			GenderCode,																															-- Employees Gender
			'U',																																-- Employees Marital Status
			Case When C.AdminAreaCode In ('SIL','STD','SIS') Then 'STD' Else 'LTD' End,															-- Product
			Case
				When H.Keyfield1 Is Null And IsNull (CS.ClaimStatusReasonCode,'') <> 'RECUR' Then 'Yes' 
				When CS.ClaimStatusReasonCode = 'RECUR' Then 'No' 
--				Else 'No' 
			End,																																-- New 
			--Recurrent',
			Case When H.Keyfield1 Is Null And CS.ClaimStatusReasonCode = 'RECUR' Then C.ClaimId End,											-- Claim Number 
			Case When H.Keyfield1 Is Null And CS.ClaimStatusReasonCode = 'RECUR' Then Convert (Varchar,CLI.LastWorkDate,101) End,				-- Last Date Worked
			Case When H.Keyfield1 Is Null And CS.ClaimStatusReasonCode = 'RECUR' Then Convert (Varchar,CLI.DisabilityBeginDate,101) End,		-- Date of Disability
			Case When	H.Keyfield1 Is Null
					And CS.ClaimStatusReasonCode = 'RECUR' 
					And CS.ClaimStatusEventCode = 'CL'
					And CS.ClaimStatusTypeCode <> 'PAYINP' Then Convert (Varchar,DateAdd (dd,-1,CS.ClaimStatusEffectiveDate),101) 
				When	H.Keyfield1 Is Null
					And CS.ClaimStatusReasonCode = 'RECUR' Then Convert (Varchar,LTD.PlanMaximumDurationDate,101)
			End,																																-- Disability Approve Thru
			Case
				When	H.Keyfield1 Is Null
					And CS.ClaimStatusReasonCode = 'RECUR' 
					And CPD.ClaimId Is not Null Then 'Y' 
				When	H.Keyfield1 Is Null
					And CS.ClaimStatusReasonCode = 'RECUR' 
					And CPD.ClaimId Is Null Then 'N' 
			End,																																-- Partial Disability Indicator
			--Initial Claim',
			Case
				When H.Keyfield1 Is Null And CS.ClaimStatusReasonCode In ('172','PREX') Then 'DE'
				When H.Keyfield1 Is Null And CS.ClaimStatusReasonCode <> 'RECUR' Then JDC.Field4
			End,																																-- Claim Status
			Case When H.Keyfield1 Is Null And CS.ClaimStatusReasonCode <> 'RECUR' Then Convert (Varchar,CLI.LastWorkDate,101) End,				-- Last Date Worked
			Case When H.Keyfield1 Is Null And CS.ClaimStatusReasonCode <> 'RECUR' Then Convert (Varchar,CLI.DisabilityBeginDate,101) End,		-- Date of Disability
			Case When H.Keyfield1 Is Null And CS.ClaimStatusReasonCode <> 'RECUR' Then '78099' End,												-- ICDCode
			Case When H.Keyfield1 Is Null And CS.ClaimStatusReasonCode <> 'RECUR' Then '09' End,												-- ICD Code Indicator
			Case 
				When H.Keyfield1 Is Null And CS.ClaimStatusReasonCode <> 'RECUR' Then Convert(VarChar,IsNull(DateAdd (Day,1,LTD.UserEliminationPeriodEndDate),DateAdd (Day,1, LTD.PlanEliminationPeriodEndDate)),101)
			End,																																--Benefit Begin Date
			Case When H.Keyfield1 Is Null And CS.ClaimStatusReasonCode <> 'RECUR' Then Convert (Varchar,LTD.PlanMaximumDurationDate,101) End,	-- Benefit End Date
			Case When	H.Keyfield1 Is Null 
					And	CS.ClaimStatusReasonCode <> 'RECUR' 
					And CS.ClaimStatusEventCode = 'CL'
					And CS.ClaimStatusTypeCode <> 'PAYINP' Then Convert (Varchar,DateAdd (dd,-1,CS.ClaimStatusEffectiveDate),101) 
				When	H.Keyfield1 Is Null 
					And	CS.ClaimStatusReasonCode <> 'RECUR' Then Convert (Varchar,LTD.PlanMaximumDurationDate,101)
			End,																																-- Disability Approve Thru
			--Disability Claim Information (Status Changes)',
			Case
				When H.Keyfield1 Is Not Null And CS.ClaimStatusReasonCode In ('172','PREX') Then 'DE'
				When H.Keyfield1 Is Not Null Then JDC.Field4
			End,																																-- Claim Status
			Case
				When	CS.ClaimStatusReasonCode In ('172','PREX')
					And	H.Keyfield1 Is Not Null Then 'PXCN'
				When	H.Keyfield1 Is Not Null Then JDC.Field5
			End,																																-- Status Reason
			Case
				When IsNull (H.Field32,H.Field40) <> 'CL' And CS.ClaimStatusEventCode = 'CL' Then Convert (Varchar,DateAdd (dd,-1,CS.ClaimStatusEffectiveDate),101) 
			End,																																-- Closed Date
			Case
				When IsNull (H.Field32,H.Field40) = 'CL' And CS.ClaimStatusEventCode <> 'CL' Then Convert (Varchar,DateAdd (dd,-1,CS.BeginRowDate),101)
			End,																																-- Reopen Date
			Case When IsNull (H.Field32,H.Field40) = 'CL' And CS.ClaimStatusEventCode <> 'CL' Then 'AD'  End,									-- ReOpen Reason
			Case When H.Keyfield1 Is Not Null Then Convert (Varchar,ME.DeathDate,101) End,														-- Date of Death
			Null,																																-- Note

			--Coverage Information',
			'0',																																-- Number of Life Plan Records
			Null,																																-- Report Number
			Null,																																-- Sub Code
			Null,																																-- Branch
			Null,																																-- Life Plan Code
			Null,																																-- Coverage Amount at time of Leave
			Null,																																-- Coverage Begin Date
			Null,																																-- Coverage End Date
			Null,																																-- EOI Required
			Null,																																-- Date EOI Approved
			Null,																																-- Benefit Pay Definition on Date last worked
			Null,																																-- Frozen Benefit Pay on Date last worked
			Null,																																-- Frozen Effective Date 
			Null,																																-- Current Effective Date
			Null,																																-- Current Benefit Pay on Date last worked
			'0',																																-- Number of Dependents
			Null,																																-- Dependent Last Name
			Null,																																-- Dependent First Name
			Null,																																-- Date of Birth
			Null,																																-- Dependents SSN
			Null,																																-- Relationship to Insured
			Null,																																-- Filler'
			Case
				When CS.ClaimStatusReasonCode In ('172','PREX') Then 'DE'
				Else JDC.Field4
			End,																																-- Claim Status (Initial / Change)
			Convert (Varchar,CLI.LastWorkDate,101),																								-- Last Date Worked
			Convert (Varchar,CLI.DisabilityBeginDate,101),																						-- Date of Disability
			Convert(VarChar,IsNull(DateAdd (Day,1,LTD.UserEliminationPeriodEndDate),DateAdd (Day,1, LTD.PlanEliminationPeriodEndDate)),101),	-- Benefit Begin Date
			Convert (Varchar,LTD.PlanMaximumDurationDate,101),																					-- Benefit End Date
			Case When	CS.ClaimStatusEventCode = 'CL'
					And CS.ClaimStatusTypeCode <> 'PAYINP' Then Convert (Varchar,DateAdd (dd,-1,CS.ClaimStatusEffectiveDate),101) 
				Else Convert (Varchar,LTD.PlanMaximumDurationDate,101)
			End																,																	-- Disability Approve Thru
			Case
				When	CS.ClaimStatusReasonCode In ('172','PREX')Then 'PXCN'
				Else JDC.Field5
			End,																																-- Status Reason
			Case
				When IsNull (H.Field32,H.Field40) = 'OP' And CS.ClaimStatusEventCode = 'CL' Then Convert (Varchar,DateAdd (dd,-1,CS.ClaimStatusEffectiveDate),101) 
			End,																																-- Closed Date
			Case
				When IsNull (H.Field32,H.Field40) = 'CL' And CS.ClaimStatusEventCode = 'OP' Then Convert (Varchar,DateAdd (dd,-1,CS.BeginRowDate),101)
			End,																																-- Reopen Date
			Case When IsNull (H.Field32,H.Field40) = 'CL' And CS.ClaimStatusEventCode = 'OP' Then 'AD'  End,									-- ReOpen Reason
			Convert (Varchar,ME.DeathDate,101)																									-- Date of Death
		From DataIOClaim C
		Inner Join DataIOIndividualAgreement IA
			On	IA.mapJobId =  C.mapJobId
			And	IA.ClaimId = C.ClaimId
		Inner Join DataIOMember ME
			On	ME.mapJobID = C.mapJobID
			And ME.SubscriberID = C.SubscriberID
		Inner Join (Select ClaimId,
							ClaimStatusEventCode,
							ClaimStatusTypeCode,
							ClaimStatusReasonCode,
							ClaimStatusEffectiveDate,
							BeginRowDate,
							RowCreateDate,
							Row_Number () Over (Partition By ClaimId Order By RowCreateDate Desc) As Latest
					From DataIOClaimStatus
					Where mapJobID = @intJobID) As CS
			On	CS.ClaimID = C.ClaimID
			And CS.Latest =1
		Inner Join DataIOClaimantInfo CLI
			On	CLI.mapJobID = C.mapJobID	
			And CLI.ClaimID = C.ClaimID
		Inner Join DataIOInsuredClaimInfo CI
			On	CI.mapJobID = C.mapJobID
			And CI.ClaimID = C.ClaimID
		Inner Join DataIOLTDClaimCoverage LTD
			On	LTD.mapJobID = C.mapJobID
			And	LTD.ClaimID = C.ClaimID
		Inner Join DataIOPolicyDivision PD
			On	PD.mapJobID = IA.mapJobID
			And PD.PolicyID = IA.PolicyID
			And PD.DivisionID = IA.DivisionID
		Left Join ArchiveDataIOGeneric_200 H
			On	H.mapJobId = C.mapJobId
			And	H.mapRecordType = 'DT'
			And H.Keyfield1 = C.ClaimId
			And H.Keyfield2 = C.ClaimId
			And H.Keyfield3 = C.ClaimId
		Left Join DataIOClaimPayment CP 
			On	CP.mapJobId = C.mapJobId
			AND	CP.ClaimID = C.ClaimID                  
		Left Join DataIOClaimPaymentDetail CPD                   
			On	CPD.mapJobId = CP.mapJobId
			And	CPD.ClaimID = CP.ClaimID                  
			And	CP.ClaimPaymentID = CPD.ClaimPaymentID                  
			And CPD.ComponentCode in ('PBB','RBB')
		Left Join mapJobDataConfig JDC
			On	LTD.mapjobid = JDC.mapjobid
			And JDC.mapjobdataconfigdetailid = 315
			And CS.claimstatuseventCode = JDC.field1
			And CS.ClaimStatusTypeCode = JDC.Field2
			And CS.claimstatusreasoncode = JDC.field3
	Where C.mapJobId =  @intJobID
		And	(	CS.ClaimStatusTypeCode = 'Advpay'
			 or CS.ClaimStatusTypeCode = 'PAYINP'
			 or CS.ClaimStatusTypeCode = 'TERM'
			 or CS.ClaimStatusReasonCode In ('172','PREX'))
		And IsNull (ME.Address1,'') <> ''
		And IsNull (IsNull(DateAdd (Day,1,LTD.UserEliminationPeriodEndDate),DateAdd (Day,1, LTD.PlanEliminationPeriodEndDate)),DateAdd (dd,1,@RunDate)) <= @RunDate
		And CLI.DisabilityBeginDate >= '01-01-2020'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


		/******************************************************************
		 Remove special characters
		*******************************************************************/
		Set @varLogMsg = 'Remove special characters'

		Update D
			Set Field10 = Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Field10,'.',''),'<',''),'(',''),'|',''),'!',''),'*',''),')',''),';',''),'¬',''),'/',''),',',''),'>',''),'?',''),':',''),'#',''),'@',''),'''',''),'"',''),'\',''),
				Field11 = Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Field11,'.',''),'<',''),'(',''),'|',''),'!',''),'*',''),')',''),';',''),'¬',''),'/',''),',',''),'>',''),'?',''),':',''),'#',''),'@',''),'''',''),'"',''),'\',''),
				Field12 = Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Field12,'.',''),'<',''),'(',''),'|',''),'!',''),'*',''),')',''),';',''),'¬',''),'/',''),',',''),'>',''),'?',''),':',''),'#',''),'@',''),'''',''),'"',''),'\',''),
				Field16 = Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Field16,'.',''),'<',''),'(',''),'|',''),'!',''),'*',''),')',''),';',''),'¬',''),'/',''),',',''),'>',''),'?',''),':',''),'#',''),'@',''),'''',''),'"',''),'\',''),
				Field17 = Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Field17,'.',''),'<',''),'(',''),'|',''),'!',''),'*',''),')',''),';',''),'¬',''),'/',''),',',''),'>',''),'?',''),':',''),'#',''),'@',''),'''',''),'"',''),'\',''),
				Field18 = Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Field18,'.',''),'<',''),'(',''),'|',''),'!',''),'*',''),')',''),';',''),'¬',''),'/',''),',',''),'>',''),'?',''),':',''),'#',''),'@',''),'''',''),'"',''),'\',''),
				Field19 = Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Field19,'.',''),'<',''),'(',''),'|',''),'!',''),'*',''),')',''),';',''),'¬',''),'/',''),',',''),'>',''),'?',''),':',''),'#',''),'@',''),'''',''),'"',''),'\',''),
				Field20 = Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Field20,'.',''),'<',''),'(',''),'|',''),'!',''),'*',''),')',''),';',''),'¬',''),'/',''),',',''),'>',''),'?',''),':',''),'#',''),'@',''),'''',''),'"',''),'\','')
		From DataIOGeneric_200 D
	Where	D.mapJobId =  @intJobID
		And	D.mapRecordType = 'DT'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
--Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (Replace (@Str,'.',''),'<',''),'(',''),'|',''),'!',''),'*',''),')',''),';',''),'¬',''),'/',''),',',''),'>',''),'?',''),':',''),'#',''),'@',''),'''',''),'"',''),'\','')
		/******************************************************************
		 Set mapActionCode for Changes
		*******************************************************************/
		Set @varLogMsg = 'Set mapActionCode for Changes'

		Update D
			Set mapActionCode = 'C',
				Field33 = Case When IsNull (D.Field70,'') <> IsNull (H.Field70,'') Then D.Field70 End,
				Field34 = Case When IsNull (D.Field71,'') <> IsNull (H.Field71,'') Then D.Field71 End,
				Field37 = Case When IsNull (D.Field72,'') <> IsNull (H.Field72,'') Then D.Field72 End,
				Field38 = Case When IsNull (D.Field73,'') <> IsNull (H.Field73,'') Then D.Field73 End,
				Field39 = Case When IsNull (D.Field74,'') <> IsNull (H.Field74,'') Then D.Field74 End
		From DataIOGeneric_200 D
		Inner Join ArchiveDataIOGeneric_200 H
			On	H.mapJobId = D.mapJobId
			And	H.mapRecordType = D.mapRecordType 
			And H.Keyfield1 = D.Keyfield1
			And H.Keyfield2 = D.Keyfield2
			And H.Keyfield3 = D.Keyfield3
	Where	D.mapJobId =  @intJobID
		And	D.mapRecordType = 'DT'
		And D.mapActionCode Is Null
		And	(	IsNull (D.Field69,'') <> IsNull (H.Field69,'')
			 or	IsNull (D.Field70,'') <> IsNull (H.Field70,'')
			 or	IsNull (D.Field71,'') <> IsNull (H.Field71,'')
			 or	IsNull (D.Field72,'') <> IsNull (H.Field72,'')
			 or	IsNull (D.Field73,'') <> IsNull (H.Field73,'')
			 or	IsNull (D.Field74,'') <> IsNull (H.Field74,'')
			 or	IsNull (D.Field75,'') <> IsNull (H.Field75,'')
			 or	IsNull (D.Field76,'') <> IsNull (H.Field76,'')
			 or	IsNull (D.Field77,'') <> IsNull (H.Field77,'')
			 or	IsNull (D.Field78,'') <> IsNull (H.Field78,'')
			 or	IsNull (D.Field79,'') <> IsNull (H.Field79,''))

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	End Try

	Begin Catch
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

Go

exec dba.stagetodbo
Go
