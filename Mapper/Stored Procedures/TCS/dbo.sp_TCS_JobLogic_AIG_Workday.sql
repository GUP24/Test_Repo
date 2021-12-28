Create Procedure stage.sp_TCS_JobLogic_AIG_Workday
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
	Purpose	:	This Proc will run job-specific logic for AIG

	Inputs	:	ClientID
				JobID
				TestMode
				AuditMode
				TrackChanges
			
	Returns	:	None

	Authors	:	Sean Macklin	15-March-2019

	History	:	

	Notes	:		

	*******************************************************************/

	Declare	@intError				int
	Declare	@varMessage				varchar(255)
	Declare	@varSPName				varchar(50)

	Declare @varLogMsg				varchar(500)
	Declare @vcRegValue				varchar(255)
	Declare @dRunDate				Date
	Declare	@sRunDate				VarChar(8)
	Declare @RowCount				Int
	Declare @iRunLogId				Int
	Declare @MinLength				Int = 5

	Declare @AddDaysForERTWCalc		Int = 29
	Declare @AddDaysForPendingLeave Int = 29
	/*
		Declare	@intClientID		int
		Declare	@intJobID			int
		Declare	@intJobRunLogID		int
		Declare	@intTestMode		int
		Declare	@intAuditMode		int
		Declare	@intTrackChanges	int

		Set 	@intClientID		= 22017
		SET		@intJobID 			= 6452
		SET		@intJobRunLogID		= -1
		SET		@intTestMode 		= 1
		SET		@intAuditMode		= 0
		SET		@intTrackChanges	= 0
	*/

	Begin Try

		Set @varSPName	= OBJECT_NAME(@@PROCID)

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
			Set @dRunDate = GetDate()
		End
		Else
		Begin
			Set @dRunDate = Convert (Date, @vcRegValue)
		End

		Set @sRunDate = Convert (VarChar(8),@dRunDate,112) 
		Set @vcRegValue = Null

		Set @varLogMsg = @varLogMsg + ' - ' + @sRunDate
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Get RestoreArchiveFromLoadLogID
		*******************************************************************/
		Set @varLogMsg = 'Get RestoreArchiveFromLoadLogID'

		Exec sp_mapGetDBRegValue @intClientID,
								@intJobID,
								'RestoreArchiveFromLoadLogID',
								@vcRegValue OUTPUT

		If (@vcRegValue Is Null)
		Begin
			Set @iRunLogId = -1
		End
		Else
		Begin
			Set @iRunLogId = Convert (Int, @vcRegValue)
		End

		Set @vcRegValue = Null

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@iRunLogId)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Header Record Mapping
		*******************************************************************/
		Set @varLogMsg = 'Header Record Mapping'

		Insert Into DataIOGenericFMLA (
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
			Field3)
		Select Distinct
			@intJobID,													-- mapJobID
			@intJobRunLogID,											-- mapJobRunLogID
			0,															-- mapDirectionFlag
			@intSystemID,												-- mapSystemID
			@intClientID,												-- mapClientID
			'HD',														-- mapRecordType
			Null,														-- mapActionCode
			Null,														-- mapErrorCode
			'H',														-- KeyField1
			'H',														-- KeyField2
			'H',														-- KeyField3
			'H',														-- RecordType
			'AIG',														-- Company ID 
			Replace (Convert(VarChar(10), @dRunDate, 101),'/','')		-- As-of-Date 

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Build List of last sent records
		*************************************************************************/	
		Set @varLogMsg = 'Build List of last sent records'

		Select Distinct
			H.KeyField1,
			H.KeyField2,
			H.KeyField3,
			H.mapJobRunLogId,
			H.Field1 As RecordType,
			H.Field2 As EmployeeID,
			H.Field3 As EmployeeName,
			H.Field4 As SocialSecurityNumber,
			H.Field5 As OriginalLeaveStartDate,
			H.Field6 As ActionCode,
			H.Field7 As ActionReasonCode,
			H.Field8 As ExpectedReturnToWorkDate,
			H.Field9 As ActualReturnToWorkDate,
			H.Field10 As CorrectionIndicator,
			H.Field11 As CancellationIndicator,
			H.Field12 As ActionReasonEffectiveDate,
			H.Field13 As CaseNumber,
			H.Field14 As CategoryMinor,
			H.Field15 As OriginalStartDate,
			H.Field16 As WorkState
		Into #TmpLastSentRecords
		From ArchiveDataIOGenericFMLAHistory H
		Where H.mapJobID = @intJobID
			And H.mapRecordType = 'DT'
			And H.mapDirectionFlag = 0
			And H.mapErrorCode Is Null
			And H.mapActionCode In ('N','C')
			And H.mapJobRunLogId = (Select Max (H2.mapJobRunLogId)
											From ArchiveDataIOGenericFMLAHistory H2
											Where H2.mapJobID = H.mapJobId
												And H2.mapRecordType = 'DT'
												And H2.mapDirectionFlag = 0
												And H2.mapErrorCode Is Null
												And H2.mapActionCode In ('N','C')
												And H2.KeyField1 = H.KeyField1
												And H2.KeyField2 = H.KeyField2
												And H2.KeyField3 = H.KeyField3)

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)

		Create NonClustered Index ix_TmpLastSentRecords
		On #TmpLastSentRecords (CancellationIndicator)
		Include (KeyField1,KeyField2,KeyField3)
		
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Sent RTW
		*******************************************************************/
		Set @varLogMsg = 'Build Sent RTW'

		Select
			KeyField1,
			Cast (Stuff (stuff(D.Field9,3,0,'/'),6,0,'/') As Date) As RTWDate
		Into #TmpRTW
		From ArchiveDataIOGenericFMLAHistory D
		Where	D.mapJobId = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode In ('N','C')
			And D.Field9 Is Not Null
			And D.mapDataChangeDate = (Select Max (D2.mapDataChangeDate)
										From ArchiveDataIOGenericFMLAHistory D2
										Where	D2.mapJobId = @intJobID
											And D2.mapRecordType = 'DT'
											And D2.mapDirectionFlag = 0
											And D2.mapErrorCode Is Null
											And D2.mapActionCode In ('N','C')
											And D2.KeyField1 = D.KeyField1
											And D2.Field9 Is Not Null)

		Set @varLogMsg = @varLogMsg + ' - ' + @sRunDate

		Create Index Idx On #TmpRTW (KeyField1)

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Action Reasons
		*******************************************************************/
		Set @varLogMsg = 'Build Action Reasons'

		Declare @StateProtections Table (StateDescription VarChar (255))

		Insert Into @StateProtections (StateDescription)
		Select 'AK Victim of Crime' Union All
		Select 'AL Election Officials Leave' Union All
		Select 'AL Victim of Crime' Union All
		Select 'AR Bone Marrow or Organ Donation' Union All
		Select 'AR Victim of Crime' Union All
		Select 'AZ Victims'' Rights' Union All
		Select 'CA Family Rights Act (CFRA)' Union All
		Select 'CA Civil Air Patrol' Union All
		Select 'CA LEAVE FOR DOMESTIC VIOLENCE' Union All
		Select 'CA Emergency Duty' Union All
		Select 'CA Emergency Personnel Training' Union All
		Select 'CA Family Military' Union All
		Select 'CA Kin Care / Sick Leave' Union All
		Select 'CA New Parent Leave Act' Union All
		Select 'CA Paid Donor Leave (Bone Marrow)' Union All
		Select 'CA Paid Donor Leave (Organ)' Union All
		Select 'CA Pregnancy Disability Leave' Union All
		Select 'CA Leave to Participate in Drug or Alcohol Rehabilitation' Union All
		Select 'CA Leave to Participate in School Activities' Union All
		Select 'CA Leave to Appear for School Disciplinary Matters' Union All
		Select 'CA Victim and Witness Leave' Union All
		Select 'CO Anti-Discrimination' Union All
		Select 'CO Civil Air Patrol' Union All
		Select 'CO Victim of Domestic Violence' Union All
		Select 'CO FAMILY CARE ACT' Union All
		Select 'CO Volunteer Firefighter' Union All
		Select 'CO Qualified Volunteer' Union All
		Select 'CT Election Officials Gen Assembly' Union All
		Select 'CT Election Officials Municipal-State' Union All
		Select 'CT Fair Employment Practices' Union All
		Select 'CT Leave for Victims of Family Violence' Union All
		Select 'CT Family and Medical Leave' Union All
		Select 'CT FMLA MILITARY CAREGIVER' Union All
		Select 'CT Paid Sick Leave' Union All
		Select 'CT Volunteer Firefighter or Ambulance Service Member' Union All
		Select 'CT EMPLOYMENT PROTECTION FOR WITNESSES AND VICTIMS OF CRIME' Union All
		Select 'DC Anti-Discrimination' Union All
		Select 'DC Family and Medical Leave - Family' Union All
		Select 'DC Family and Medical Leave - Medical' Union All
		Select 'DC Parental Leave' Union All
		Select 'DC Employee Sick Leave' Union All
		Select 'DE Anti-Discrimination (DE Anti-Discriminate)' Union All
		Select 'DE Election Officials Leave' Union All
		Select 'DE Victim of Crime' Union All
		Select 'DE VOLUNTEER EMERGENCY RESPONDERS JOB PROTECTION ACT' Union All
		Select 'FL Civil Air Patrol' Union All
		Select 'FL Victim Leave' Union All
		Select 'FL Witness Leave' Union All
		Select 'GA Court Appearance and Jury Duty Leave' Union All
		Select 'HI Anti-Discrimination' Union All
		Select 'HI LEAVE OF ABSENCE FOR ORGAN, BONE MARROW, OR PERIPHERAL BLOOD STEM CELL DONATION' Union All
		Select 'HI LEAVE OF ABSENCE FOR ORGAN, BONE MARROW, OR PERIPHERAL BLOOD STEM CELL DONATION' Union All
		Select 'HI Family Leave' Union All
		Select 'HI Victim''s Leave' Union All
		Select 'HI Witness Leave' Union All
		Select 'IA Civil Rights Act' Union All
		Select 'IA Drinking Drivers Course Leave' Union All
		Select 'IA Election Officials Leave' Union All
		Select 'IA Veterans Day Leave' Union All
		Select 'IA Volunteer Emergency Services Job Protection Act' Union All
		Select 'IA Witness Leave' Union All
		Select 'IL ANTI-DISCRIMINATION LAW' Union All
		Select 'IL Employee Blood Donation Leave Act' Union All
		Select 'IL Child Bereavement Leave' Union All
		Select 'IL Civil Air Patrol Leave Act' Union All
		Select 'IL Election Officials Leave' Union All
		Select 'IL Emergency Workers Job Protection Act' Union All
		Select 'IL Family Military Leave Act' Union All
		Select 'IL School Visitation Rights Act' Union All
		Select 'IL Employee Sick Leave (IL Sick Leave)' Union All
		Select 'IL Victims'' Economic Security and Safety Act' Union All
		Select 'IL Witness Leave' Union All
		Select 'IN Civil Air Patrol' Union All
		Select 'IN Military Family Leave Act' Union All
		Select 'IN Volunteer Emergency Leave' Union All
		Select 'IN Witness Leave' Union All
		Select 'KS Anti-Discrimination' Union All
		Select 'KS Victims Leave' Union All
		Select 'KS VOLUNTEER FIREFIGHTER LEAVE' Union All
		Select 'KY Adoption Leave' Union All
		Select 'KY Election Officials Leave' Union All
		Select 'KY Emergency Response Leave - Injury' Union All
		Select 'KY Emergency Response Leave - Respond' Union All
		Select 'KY Witness Leave' Union All
		Select 'LA Anti-Discrimination' Union All
		Select 'LA Bone Marrow Donor Leave' Union All
		Select 'LA Volunteer First Responders' Union All
		Select 'LA School and Daycare Conference & Activities' Union All
		Select 'LA LEAVE FOR VETERAN APPOINTMENTS' Union All
		Select 'MA Fair Employment Practices' Union All
		Select 'MA PARENTAL LEAVE' Union All
		Select 'MA Small Necessities Leave' Union All
		Select 'MA Veterans Day Leave' Union All
		Select 'MA Victims'' and Witnesses'' Rights' Union All
		Select 'MA Victim of Crime' Union All
		Select 'MA Volunteer Firefighters' Union All
		Select 'MD ANTI-DISCRIMINATION' Union All
		Select 'MD Civil Air Patrol Leave' Union All
		Select 'MD Leave for Illness of Immediate Family' Union All
		Select 'MD LEAVE FOR DEPLOYMENT OF FAMILY MEMBERS IN THE ARMED FORCES' Union All
		Select 'MD Parental Leave (MD Parental)' Union All
		Select 'MD Victim and Witness Leave' Union All
		Select 'MD Volunteer Activities Leave' Union All
		Select 'ME Election Officials Leave' Union All
		Select 'ME Family Medical Leave' Union All
		Select 'ME Family Military Leave' Union All
		Select 'ME Family Sick Leave' Union All
		Select 'ME Firefighter Leave' Union All
		Select 'ME HUMAN RIGHTS ACT' Union All
		Select 'ME Extreme Public Health Emergency Leave' Union All
		Select 'ME Employment Leave for Victims of Violence' Union All
		Select 'MI Civil Air Patrol' Union All
		Select 'MI Crime Victim''s Rights Act' Union All
		Select 'MI Emergency Management Act Paid' Union All
		Select 'MI Emergency Management Act Unpaid' Union All
		Select 'MN Blood Donation Leave' Union All
		Select 'MN Bone Marrow Donation Leave' Union All
		Select 'MN Leave for Civil Air Patrol Service' Union All
		Select 'MN Domestic Abuse Act' Union All
		Select 'MN Election Officials Leave' Union All
		Select 'MN Harassment Victim Leave' Union All
		Select 'MN Leave to Attend Military Ceremonies' Union All
		Select 'MN Leave for Family Members of Military Personnel' Union All
		Select 'MN Parenting Leave for School Conference and Activities' Union All
		Select 'MN Parenting Leave for Pregnancy, Birth or Adoption' Union All
		Select 'MN Quarantine Leave Law' Union All
		Select 'MN SICK LEAVE BENEFITS - CARE OF RELATIVES' Union All
		Select 'MN Victims'' and Witnesses'' Rights' Union All
		Select 'MO Civil Air Patrol Leave' Union All
		Select 'MO Emergency Response Leave' Union All
		Select 'MO HUMAN RIGHTS ACT' Union All
		Select 'MO Victims and Witnesses Rights' Union All
		Select 'MS Victim''s Rights' Union All
		Select 'MT EMERGENCY SERVICES' Union All
		Select 'MT Maternity Leave' Union All
		Select 'MT Victim Leave' Union All
		Select 'NC Victims of Domestic Violence' Union All
		Select 'NC Leave for Parental Involvement in Schools' Union All
		Select 'NC Leave for Volunteer Emergency Personnel' Union All
		Select 'ND VOLUNTEER EMERGENCY RESPONDER' Union All
		Select 'ND Uniform Jury Selection and Service Act' Union All
		Select 'NE ANTI-DISCRIMINATION' Union All
		Select 'NE Election Officials Leave' Union All
		Select 'NE Family Military Leave' Union All
		Select 'NE VOLUNTEER EMERGENCY RESPONDERS JOB PROTECTION ACT' Union All
		Select 'NH Anti-Discrimination' Union All
		Select 'NH Crime Victim Employment Leave Act' Union All
		Select 'NH State of Emergency Leave' Union All
		Select 'NH Veterans Day Leave law' Union All
		Select 'NJ ANTI-DISCRIMINATION' Union All
		Select 'NJ Family Leave Act' Union All
		Select 'NJ SECURITY AND FINANCIAL EMPOWERMENT ACT' Union All
		Select 'NJ Employment Protection for Volunteer Emergency Responder' Union All
		Select 'NM Victims of Domestic Violence Leave' Union All
		Select 'NM Volunteer Emergency Responder Leave' Union All
		Select 'NV Anti-Discrimination' Union All
		Select 'NV Court Appearance with Child Leave' Union All
		Select 'NV Election Officials Leave' Union All
		Select 'NV School Activities Leave' Union All
		Select 'NV School Visitation Leave' Union All
		Select 'NV Victim of Crime' Union All
		Select 'NV Volunteer Ambulance Driver & Attendants/Volunteer Firefighters' Union All
		Select 'NV Witness Leave' Union All
		Select 'NY Blood Donation Leave' Union All
		Select 'NY Bone Marrow Donation Leave' Union All
		Select 'NY Military Spouses Leave Law' Union All
		Select 'NY VOLUNTEER EMERGENCY' Union All
		Select 'NY Witness or Victim Leave' Union All
		Select 'OH Leave to Attend Court Proceedings' Union All
		Select 'OH Fair Employment Practices' Union All
		Select 'OH Family Military Leave' Union All
		Select 'OH Victim''s Rights Leave' Union All
		Select 'OH Leave for Volunteer Emergency Personnel' Union All
		Select 'OK Anti-Discrimination' Union All
		Select 'OR Bone Marrow Donation Leave' Union All
		Select 'OR Court Apprearance with Child Leave' Union All
		Select 'OR Leave to Attend Criminal Proceedings' Union All
		Select 'OR Leave due to Domestic Violence, Sexual Assault, or Stalking' Union All
		Select 'OR Election Officials Leave' Union All
		Select 'OR FAMILY MEDICAL LEAVE LAW - MISC A' Union All
		Select 'OR - FAMILY MEDICAL - MAT(DIS) (B)' Union All
		Select 'OR FAMILY MEDICAL LEAVE LAW NSHC CHILD (C)' Union All
		Select 'OR Military Family Leave Act' Union All
		Select 'OR Search and Rescue Volunteer Leave' Union All
		Select 'OR Veterans Day Leave law' Union All
		Select 'OR Volunteer Firefighter Leave' Union All
		Select 'OR Witness Leave' Union All
		Select 'Philadelphia''s Leave due to Domestic Violence, Sexual Assault or Stalking law' Union All
		Select 'PA PREGNANCY, CHILDBIRTH AND CHILDREARING' Union All
		Select 'PA Victim and Witness Leave' Union All
		Select 'PA VOLUNTEER FIREFIGHTER LEAVE' Union All
		Select 'RI COURT ATTENDANCE' Union All
		Select 'RI Victims of Domestic Abuse' Union All
		Select 'RI Fair Employment Practices Act' Union All
		Select 'RI Family Military Leave Act' Union All
		Select 'RI Parental and Family Medical Leave Act' Union All
		Select 'RI Parental and Family Medical Leave Act (School Involvement Leave)' Union All
		Select 'RI TEMPORARY CAREGIVER INSURANCE' Union All
		Select 'RI Victim''s Economic Security and Safety' Union All
		Select 'RI VOLUNTEER FIREFIGHTER AND EMERGENCY TECHNICIANS LEAVE' Union All
		Select 'SC Leave to Donate Bone Marrow' Union All
		Select 'SC Human Affairs' Union All
		Select 'SC Employment Protection during Quarantine Leave' Union All
		Select 'SC Victim and Witness Leave' Union All
		Select 'SC Volunteer Firefighter and Emergency Medical Services Personnel Job Protection Act' Union All
		Select 'SD ANTI-DISCRIMINATION' Union All
		Select 'SD Election Officials Leave' Union All
		Select 'TN Leave for Adoption, Pregnancy, Childbirth and Nursing' Union All
		Select 'TN VOLUNTEER RESCUE SQUAD' Union All
		Select 'TN Volunteer Firefighters' Union All
		Select 'TX Election Officials Leave' Union All
		Select 'TX Emergency Evacuation Leave' Union All
		Select 'TX Witness Leave' Union All
		Select 'VA Civil Air Patrol' Union All
		Select 'VA Court Appearance and Jury Duty Leave' Union All
		Select 'VA Crime Victims Leave' Union All
		Select 'VA Election Officials Leave' Union All
		Select 'VT Crime Victims' Union All
		Select 'VT Election Officials Leave' Union All
		Select 'VT Parental and Family Leave' Union All
		Select 'VT Short-Term Family Leave' Union All
		Select 'VT Town Meeting Leave' Union All
		Select 'VT Victim Leave' Union All
		Select 'VT Witness Leave' Union All
		Select 'WA Law Against Discrimination' Union All
		Select 'WA Domestic Violence Leave' Union All
		Select 'WA Family Care Act' Union All
		Select 'WA Family Leave' Union All
		Select 'WA Military Family Leave Act' Union All
		Select 'WA Leave for Volunteer Firefighers, Reserve Officers or Civil Air Patrol Members' Union All
		Select 'WI Civil Air Patrol Service' Union All
		Select 'WI Donation Leave Law' Union All
		Select 'WI Election Officials Leave' Union All
		Select 'WI Family and Medical Leave - Family Leave Bonding' Union All
		Select 'WI Family and Medical Leave - Family Leave SHC' Union All
		Select 'WI Family and Medical Leave - Medical Leave' Union All
		Select 'WI Leave for Volunteer Firefighter, Emergency Medical Technician, First Responder or Ambulance Drive' Union All
		Select 'WI Witness Leave' Union All
		Select 'WV Civil Air Patrol Emergency' Union All
		Select 'WV Civil Air Patrol Training' Union All
		Select 'WV Election Officials Leave' Union All
		Select 'WV Volunteer Emergency Duty Leave' Union All
		Select 'WY Victim and Witness Rights'

		Select Distinct
			Ev.EventId,
			Lv.PeriodId,
			Case
				When lpt.longdescription = 'ADA - LEAVE' Then 'LOA'
				When lpt.longdescription = 'NON-ADA LEAVE' Then 'LOA'
				When Sp.StateDescription Is Not Null Then 'LOA'
				When LPT.LongDescription = 'AIG Unpaid Personal Leave' Then 'LOA'
				When LPT.LongDescription = 'AIG Administrative Leave Suspension Unpaid' Then 'LOA'
				When LPT.LongDescription = 'AIG Administrative Leave Suspension Paid' Then 'PLA'
				When LPT.LongDescription = 'AIG (in loco parental) Bonding Leave' Then 'PLA'
				When LPT.LongDescription = 'AIG Administrative Leave (Special) Paid' Then 'PLA'
				When LPT.LongDescription = 'AIG Administrative Leave (Special) Unpaid' Then 'LOA'
				When LPT.LongDescription = 'AIG Adoption Leave' Then 'PLA'
				When LPT.LongDescription = 'AIG Domestic Partner Leave' Then 'LOA'
				When LPT.LongDescription = 'AIG Military Paid (Active) Leave' Then 'PLA'
				When LPT.LongDescription = 'AIG Military Unpaid Leave' Then 'LOA'
				When LPT.LongDescription = 'AIG Military Reservist Paid Leave' Then 'PLA'
				When LPT.LongDescription = 'AIG Parental Leave' Then 'PLA'
				When LPT.LongDescription = 'AIG Surrogacy Leave' Then 'PLA'
				When LPT.LongDescription = 'AIG Unpaid Medical Leave' Then 'LOA'
				When LPT.LongDescription = 'AIG WC Supplement' Then 'PLA'
				When LPT.LongDescription = 'AIG WC No Supplement' Then 'LOA'
				When LPT.LongDescription = 'NY State DBL/PFL Combined' Then 'PLA'
				When LPT.LongDescription = 'NY Paid Family Leave' Then 'PLA'
				When LPPS.ProtectionStatusDescription Is Null Then 'zzz'
				When RL.LongDescription = 'Military' And LPT.LongDescription Like '%Paid%' And LPT.LongDescription Not Like '%Unpaid%' Then 'PLA'
				When RL.LongDescription = 'Military' Then 'LOA'
				When CL.LongDescription Like '%Corp%' And RL.LongDescription = 'Extended Personal' Then 'LOA'
				When CL.LongDescription Like '%Corp%' And RL.LongDescription like '%Health%' Then 'LOA'
				When LPT.LongDescription = 'AIG Parental Leave'  And RL.LongDescription = 'Newborn Mother' Then 'PLA'
				When LPT.LongDescription = 'AIG Parental Leave'  And RL.LongDescription = 'Newborn Paternity' Then 'PLA'
				When LPT.LongDescription = 'AIG Parental Leave'  And RL.LongDescription = 'Newborn Father' Then 'PLA'
				When RL.LongDescription = 'Adoption ' Then 'PLA'
				When CL.LongDescription Like '%State%' Then 'LOA'
				When lpt.longdescription = 'Pregnancy Related' Then 'LOA'                                         				
				Else 'LOA'
			End As 'ActionCode',
			Case
				When lpt.longdescription = 'ADA - LEAVE' Then 'UML'
				When lpt.longdescription = 'NON-ADA LEAVE' Then 'UML'
				When Sp.StateDescription Is Not Null Then 'STA'
				When LPT.LongDescription = 'AIG Unpaid Personal Leave' Then 'NPY'
				When LPT.LongDescription = 'AIG Administrative Leave Suspension Unpaid' Then 'SUS'
				When LPT.LongDescription = 'AIG Administrative Leave Suspension Paid' Then 'SUS'
				When LPT.LongDescription = 'AIG (in loco parental) Bonding Leave' Then 'BND'
				When LPT.LongDescription = 'AIG Administrative Leave (Special) Paid' Then 'SPC'
				When LPT.LongDescription = 'AIG Administrative Leave (Special) Unpaid' Then 'SPC'
				When LPT.LongDescription = 'AIG Adoption Leave' Then 'ADP'
				When LPT.LongDescription = 'AIG Domestic Partner Leave' Then 'DPL'
				When LPT.LongDescription = 'AIG Military Paid (Active) Leave' Then 'MIL'
				When LPT.LongDescription = 'AIG Military Unpaid Leave' Then 'MIL'
				When LPT.LongDescription = 'AIG Military Reservist Paid Leave' Then 'MIL'
				When LPT.LongDescription = 'AIG Surrogacy Leave' Then 'SUR'
				When LPT.LongDescription = 'AIG Unpaid Medical Leave' Then 'UML'
				When LPT.LongDescription = 'AIG WC Supplement' Then 'WRC'
				When LPT.LongDescription = 'AIG WC No Supplement' Then 'WRC'
				When LPT.LongDescription = 'NY State DBL/PFL Combined' Then 'PFL'
				When LPT.LongDescription = 'NY Paid Family Leave' Then 'PFL'
				When LPPS.ProtectionStatusDescription Is Null Then 'zzz'
				When RL.LongDescription = 'Military' And LPT.LongDescription Like '%Paid%' And LPT.LongDescription Not Like '%Unpaid%' Then 'MIL'
				When RL.LongDescription = 'Military' Then 'MIL'
				When CL.LongDescription Like '%Corp%' And RL.LongDescription = 'Extended Personal' Then 'NPY'
				When CL.LongDescription Like '%Corp%' And RL.LongDescription like '%Health%' Then 'UML'
				When LPT.LongDescription = 'AIG Parental Leave'  And RL.LongDescription = 'Newborn Mother' Then 'MAT'
				When LPT.LongDescription = 'AIG Parental Leave'  And RL.LongDescription = 'Newborn Paternity' Then 'PAT'
				When LPT.LongDescription = 'AIG Parental Leave'  And RL.LongDescription = 'Newborn Father' Then 'PAT'
				When LPT.LongDescription = 'AIG Parental Leave' Then 'MAT'
				When RL.LongDescription = 'Adoption ' Then 'ADP'
				When CL.LongDescription Like '%State%' Then 'STA'
				When lpt.longdescription = 'Pregnancy Related' Then 'UML'                                         				
				Else 'FML'
			End As 'ActionReasonCode',
			Case When (RL.LongDescription = 'ADA' or LPT.LongDescription like '%ADA%') And IsNull (lpt.longdescription,'') <> 'ADA - LEAVE'  And IsNull (lpt.longdescription,'') <> 'NON-ADA LEAVE' Then 'Y' Else 'N' End As Cancel,
			0 as RowOrder
		Into #TmpActions
		From DataIOFMLEvent Ev
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Ev.mapJobID
			And	Emp.PartyID = Ev.EmployeePartyID
		Inner Join DataIOFMLLEave Lv
			On	Lv.mapJobID = Ev.mapJobID
			And Lv.EventID = Ev.EventID
			And	Lv.PeriodId = Lv.PeriodId
		Inner Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = Ev.mapJobId
			And CL.ClassificationID = Lv.ClassificationID
		Inner Join DataIOFMLRefReasonForLeave RL
			On	RL.mapJobId = Ev.mapJobId
			And RL.Id = Ev.ReasonForLeaveId
		Left Join DataIOFMLLeaveProtectionStatus LPPS 
			On	LV.mapJobId = LPPS.mapJobId 
			And	LV.EventID = LPPS.EventID 
			And	LV.PeriodID = LPPS.PeriodID 
			And	(LPPS.ProtectionStatusDescription Like 'Approved%' 
				 or (LPPS.ProtectionStatusDescription = 'PENDING' 
					 And Not Exists (Select * From DataIOFMLLeaveProtectionStatus LPPS2
									Where LV.mapJobId = LPPS2.mapJobId 
									And	LV.EventID = LPPS2.EventID 
									And	LV.PeriodID = LPPS2.PeriodID 
									And	LPPS2.ProtectionStatusDescription Like 'Approved%')))
		Left Join DataIOFMLRefLeaveProtectionType LPT 
			On	LPT.mapJobID = LPPS.mapJobId 
			And LPT.ProtectionTypeID = LPPS.ProtectionTypeID 
		Left Join @StateProtections SP
			On	SP.StateDescription = LPT.LongDescription
			And CL.LongDescription Like '%State%'
		Where
			Ev.mapJobId = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Create Index Idx On #TmpActions (EventId, PeriodId, RowOrder)


		Update #TmpActions
			Set RowOrder = TA2.RowOrder
		From #TmpActions TA
		Inner Join (Select	EventId,
							PeriodId,
							ActionCode,
							ActionReasonCode,
					Dense_Rank() Over (Partition By EventId,PeriodId Order By Case ActionReasonCode When 'FML' Then 'ZZFML' When 'WRC' Then 'AAWRC' Else ActionReasonCode End, ActionCode Desc) As RowOrder
					From #TmpActions) TA2
			On	TA.EventId = TA2.EventId
			And	TA.PeriodId = TA2.PeriodId
			And	TA.ActionCode = TA2.ActionCode
			And	TA.ActionReasonCode = TA2.ActionReasonCode

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build LTD Claim List All
		*******************************************************************/
		Set @varLogMsg = 'Build LTD Claim List All'

		Select Distinct
			CL.ClaimID,
			Ev.EventID
		Into #TmpLTDClaimsALL
		From DataIOClaim Cl
		Inner Join DataIOClaimantInfo CLI
			On	CLI.SubscriberID = CL.SubscriberID
			And CLI.ClaimID = CL.ClaimID
			And CLI.mapJobID = CL.mapJobID
		Inner Join DataIOMember ME
			On	ME.SubscriberID = CL.SubscriberID
			And ME.mapJobID = CL.mapJobID
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = CLI.mapJobID
			And EMP.TaxPayerID = Replace (Me.SSN,'-','')
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobID = CLI.mapJobID
			And Ev.EmployeePartyID = EMP.PartyID
			And ABS (DateDiff (day,CLI.LastWorkDate,Ev.LastWorkDate)) < 7
		Left Join DataIOLTDClaimCoverage LCC
			On	LCC.mapJobId = Cl.mapJobId
			And LCC.ClaimId = Cl.ClaimId
		Where CL.mapJobID = @intJobID
			And (   DateAdd(d, 1, IsNull (LCC.UserEliminationPeriodEndDate,LCC.PlanEliminationPeriodEndDate)) <= DateAdd (dd,10,@drunDate)
				 or LCC.ClaimId Is Null)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build LTD Claim List
		*******************************************************************/
		Set @varLogMsg = 'Build LTD Claim List'

		Select Distinct
			CL.ClaimID,
			Ev.EventID
		Into #TmpLTDClaims
		From DataIOClaim Cl
		Inner Join DataIOClaimantInfo CLI
			On	CLI.SubscriberID = CL.SubscriberID
			And CLI.ClaimID = CL.ClaimID
			And CLI.mapJobID = CL.mapJobID
		Inner Join DataIOMember ME
			On	ME.SubscriberID = CL.SubscriberID
			And ME.mapJobID = CL.mapJobID
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = CLI.mapJobID
			And EMP.TaxPayerID = Replace (Me.SSN,'-','')
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobID = CLI.mapJobID
			And Ev.EmployeePartyID = EMP.PartyID
			And ABS (DateDiff (day,CLI.LastWorkDate,Ev.LastWorkDate)) < 7
		Where CL.mapJobID = @intJobID
			And Ev.EventId = (Select Max (Ev2.EVentId)
								From DataIOClaim Cl2
								Inner Join DataIOClaimantInfo CLI2
									On	CLI2.SubscriberID = CL2.SubscriberID
									And CLI2.ClaimID = CL2.ClaimID
									And CLI2.mapJobID = CL2.mapJobID
								Inner Join DataIOMember ME2
									On	ME2.SubscriberID = CL2.SubscriberID
									And ME2.mapJobID = CL2.mapJobID
								Inner Join DataIOFMLEmployee Emp2
									On	Emp2.mapJobID = CLI2.mapJobID
									And EMP2.TaxPayerID = Replace (Me2.SSN,'-','')
								Inner Join DataIOFMLEvent Ev2
									On	Ev2.mapJobID = CLI2.mapJobID
									And Ev2.EmployeePartyID = EMP2.PartyID
									And ABS (DateDiff (day,CLI2.LastWorkDate,Ev2.LastWorkDate)) < 7
								Where CL2.ClaimId = CL.ClaimId)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Create Index Idx On #TmpLTDClaims (ClaimId)

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Leave RTW Dates
		*******************************************************************/
		Set @varLogMsg = 'Build Leave RTW Dates'
		
		Create Table #TmpRTWDates (
			ClaimId Int,
			EventId Int,
			ConfirmedRTWDate Date)

		Create Index Idx1 On #TmpRTWDates (EventId)
		Create Index Idx2 On #TmpRTWDates (ClaimId)

		Insert Into #TmpRTWDates (
			ClaimId,
			EventId,
			ConfirmedRTWDate)
		Select Distinct
			Null,
			Ev.EventId,
			Case
--				When Ev.RTWDateTypeCode = 'C' And Ev.RTWDAte Is Not Null Then Ev.RTWDAte
				When Ev.RTWDateTypeCode = 'C' And Ev.RTWDAte Is Not Null And Not (Lv.EventId Is Null And LvInt.EventId Is Not Null) Then Ev.RTWDAte
			End As ConfirmedRTWDate
		From DataIOFMLEvent Ev
		Left Join DataIOFMLLeave Lv
			On	Lv.mapJobId=  Ev.mapJobId
			And	Lv.EventId = Ev.EventId
			And Lv.BeginDate <= DateAdd (dd,7,Ev.RTWDate)
			And Lv.EndDate >= DateAdd (dd,-7,Ev.RTWDate)
			And Lv.PeriodTypeCode = 'FULL'
		Left Join DataIOFMLLeave LvInt
			On	LvInt.mapJobId=  Ev.mapJobId
			And	LvInt.EventId = Ev.EventId
			And LvInt.BeginDate <= Ev.RTWDate
			And LvInt.EndDate >= Ev.RTWDate
			And LvInt.PeriodTypeCode <> 'FULL'
		Where Ev.mapJobId = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Claim RTW Dates
		*******************************************************************/
		Set @varLogMsg = 'Build Claim RTW Dates'

		Insert Into #TmpRTWDates (
			ClaimId ,
			EventId,
			ConfirmedRTWDate)
		Select Distinct
			C.ClaimId,
			IsNull (STD.EventID,LTD.EventId),
			Case
				When IsNull (Ev.RTWDateTypeCode,'') <> 'C' or Ev.RTWDAte Is Null Then Null
--				Else Ev.RTWDAte
				When	(IA.PolicyId = 910658
					or	IA.PolicyId = 953338
					or	C.AdminAreaCode = 'LTD')
					And DateDiff (dd,DateAdd (mm,36,DateAdd (dd,1,CLI.LastWorkDate)),Ev.RTWDAte) <= 2 Then Ev.RTWDAte
				When DateDiff (dd,CLI.DisabilityCertifyEndDate,Ev.RTWDAte) <= 2 Then Ev.RTWDAte
				Else Cast (Stuff (stuff(TLS.ActualReturnToWorkDate,3,0,'/'),6,0,'/') As Date)
			End As ConfirmedRTWDate
		From DataIOClaim C
		Inner Join DataIOClaimantInfo CLI
			On	CLI.mapJobID = C.mapJobID
			And CLI.ClaimID = C.ClaimID
		Inner Join DataIOIndividualAgreement IA
			On	IA.mapJobId = C.mapJobId
			And IA.ClaimId = C.ClaimId
		Left Join DataIOFMLEventSTDClaim STD
			On	STD.mapJobID = C.mapJobId
			And	STD.ClaimId = C.ClaimId
			And STD.EventId = (Select Top 1 STD2.EventId
								From DataIOFmlEventSTDClaim STD2
								Inner Join DataIOFmlEVent Ev2
									On	Ev2.mapJobId = STD2.mapJobId
									And	Ev2.EventId = STD2.EventId
									And Not (	 Ev2.OpenLeaveIndicatorCode = 'C'
											 And IsNull (Ev2.ClosedReasonCode,'') = 'ERROR')
								Where	STD2.mapJobID = STD.mapJobID
									And STD2.ClaimID = STD.ClaimID
								Order By
									Case When Ev2.RTWDateTypeCode = 'C' Then Cast (Ev2.RTWDate As Date) Else Cast ('9999-12-31' As Date) End,
									Ev2.EventId Desc)
		Left Join #TmpLTDClaims LTD
			On LTD.ClaimId = C.ClaimId
		Left Join DataIOFMLEvent Ev
			On	Ev.mapJobId = C.mapJobId
			And	Ev.EventID = IsNull (STD.EventID,LTD.EventId)
		Left Join #TmpLastSentRecords TLS
			On	TLS.Keyfield1 = C.ClaimId
			And TLS.ActualReturnToWorkDate Is Not NULL
			And TLS.CancellationIndicator = 'N'
		Where C.mapJobId = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Leave List
		*******************************************************************/
		Set @varLogMsg = 'Build Leave List'

		Select Distinct
			L.EventID,
			L.PeriodID,
			L.PeriodTypeCode,
			SubString (Max (Right ('0000' + Cast (IsNull (LPPS.PeriodID,1) As VarChar(3)),4) + Case LPPS.ProtectionStatusDescription
				When 'Approved' Then '6'+LPPS.ProtectionStatusDescription
				When 'APPROVED-NON COUNT' Then '5Approved'
				When 'Pending' Then '4'+LPPS.ProtectionStatusDescription
				When 'Cancelled' Then '3'+LPPS.ProtectionStatusDescription
				When 'Denied' Then '2'+LPPS.ProtectionStatusDescription
				When 'Cancelled-Error' Then '1Cancelled'
				Else '4Pending'
			End),6,25) As LeaveStatus,
			Max (Case
				When RTW.ConfirmedRTWDate Is Not Null Then 
				Case
					When DateName (dw,RTW.ConfirmedRTWDate) = 'Saturday' Then DateAdd (dd,2,RTW.ConfirmedRTWDate)
					When DateName(dw,RTW.ConfirmedRTWDate) = 'Sunday' Then DateAdd (dd,1,RTW.ConfirmedRTWDate)
					Else RTW.ConfirmedRTWDate
				End
				Else SentRTW.RTWDate
			End) As ConfirmedRTWDate,
			Cast (L.BeginDate As Date) As BeginDate,
			Cast (L.EndDate As Date) As EndDate,
			Cast (L.BeginDate As Date) As OriginalBeginDate,
			Act.ActionCode,
			Act.ActionReasonCode,
			Act.Cancel,
			0 As CurrentLeave,
			0 As EstimatedEndDateChange
		Into #TmpLeaveStatusFull
		From DataIOFMLLeave L
		Left Join DataIOFMLLeaveProtectionStatus LPPS
			On	L.mapJobId = LPPS.mapJobId
			And L.EventID	 = LPPS.EventID
			And L.PeriodID = LPPS.PeriodID
			And L.mapErrorCode Is Null
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobId = L.mapJobId
			And	Ev.EventId = L.EventId
		Inner Join #TmpActions Act
			On Act.EventId = L.EventId
			And Act.PeriodId = L.PeriodId
			And Act.ActionCode Is Not Null
			And Act.RowOrder = 1
		Left Join #TmpRTW SentRTW
			On SentRTW.KeyField1 = Cast (L.EventId As Varchar) + Right ('00' + Cast (L.PeriodId As VarChar),2)
		Inner Join #TmpRTWDates RTW
			On RTW.EventId = Ev.EventId
		Where	L.mapJobID = @intJobID
			And	L.PeriodTypeCode = 'Full'
		Group By
			L.EventID,
			L.PeriodID,
			L.PeriodTypeCode,
			L.BeginDate,
			L.EndDate,
			Act.ActionCode,
			Act.ActionReasonCode,
			Act.Cancel


		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Create Index Idx On #TmpLeaveStatusFull (EventId, PeriodId)

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Leave List - Update Confirmed RTW Date
		*******************************************************************/
		Set @varLogMsg = 'Build Leave List - Update Confirmed RTW Date'

		Update #TmpLeaveStatusFull
			Set ConfirmedRTWDate = Null
		From #TmpLeaveStatusFull T
		Where T.ConfirmedRTWDate <= T.BeginDate
	
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Leave List - Update Pending End Date
		*******************************************************************/
		Set @varLogMsg = 'Build Leave List - Update Pending End Date'

		Update #TmpLeaveStatusFull
			Set EndDate = DateAdd (dd,@AddDaysForPendingLeave,T.BeginDate),
  				EstimatedEndDateChange = 1
		From #TmpLeaveStatusFull T
		Where	T.LeaveStatus = 'Pending'
			And	IsNull (T.EndDate,'3000-12-31') = '3000-12-31'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Leave List - Get Current Period Full Leaves
		*******************************************************************/
		Set @varLogMsg = 'Build Leave List - Get Current Period Full Leaves'

		Update T
			Set CurrentLeave = 1
		From #TmpLeaveStatusFull T
		Left Join #TmpLeaveStatusFull T2
			On	T2.EventId = T.EventId
			And	T2.EndDate = DateAdd (dd,-1,T.BeginDate)
			And T2.LeaveStatus Not In ('Cancelled','Denied')
			And T2.ActionCode = T.ActionCode
			And T2.ActionReasonCode = T.ActionReasonCode
		Where T2.EventId Is Null
			And T.LeaveStatus Not In ('Cancelled','Denied')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Leave List - Update Continuos Leaves End Date
		*******************************************************************/
		Set @varLogMsg = 'Build Leave List - Update Continuos Leaves End Date'

		Update T
			Set T.EndDate = Case When IsNull (T2.EndDate,T.EndDate) = '3000-12-31' Then Null Else IsNull (T2.EndDate,T.EndDate) End
		From #TmpLeaveStatusFull T
		Left Join #TmpLeaveStatusFull T2
			On T2.EventId = T.EventId
			And T2.BeginDate >= T.BeginDate
			And T2.LeaveStatus Not In ('Cancelled','Denied')
			And T2.PeriodTypeCode = 'Full'
			And T2.ActionCode = T.ActionCode
			And T2.ActionReasonCode = T.ActionReasonCode
			And Not Exists (Select *
							From #TmpLeaveStatusFull T3
							Where T3.EventId = T2.EventId
								And T3.BeginDate = DateAdd (dd,1,T2.EndDate)
								And T3.ActionCode = T2.ActionCode
								And T3.ActionReasonCode = T2.ActionReasonCode
								And T3.LeaveStatus Not In ('Cancelled','Denied'))
			And T2.BeginDate = (Select min (T4.BeginDate)
								From #TmpLeaveStatusFull T4
								Where	T4.EventId = T.EventId
									And T4.BeginDate >= T.BeginDate
									And T4.LeaveStatus Not In ('Cancelled','Denied')
									And T4.ActionCode = T.ActionCode
									And T4.ActionReasonCode = T.ActionReasonCode
									And Not Exists (Select *
													From #TmpLeaveStatusFull T3
													Where T3.EventId = T4.EventId
														And T3.LeaveStatus Not In ('Cancelled','Denied')
														And T3.ActionCode = T4.ActionCode
														And T3.ActionReasonCode = T4.ActionReasonCode
														And T3.BeginDate = DateAdd (dd,1,T4.EndDate)))
		Where T.LeaveStatus Not In ('Cancelled','Denied')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Leave List - Update Continuos Leaves Begin Date
		*******************************************************************/
		Set @varLogMsg = 'Build Leave List - Update Continuos Leaves Begin Date'

		Update T
			Set T.BeginDate = T2.BeginDate
		From #TmpLeaveStatusFull T
		Inner Join #TmpLeaveStatusFull T2
			On T2.EventId = T.EventId
			And T2.EndDate <= T.EndDate
			And T2.LeaveStatus Not In ('Cancelled','Denied')
			And T2.PeriodTypeCode = 'Full'
			And T2.ActionCode = T.ActionCode
			And T2.ActionReasonCode = T.ActionReasonCode
			And Not Exists (Select *
							From #TmpLeaveStatusFull T3
							Where T3.EventId = T2.EventId
								And T2.BeginDate = DateAdd (dd,1,T3.EndDate)
								And T3.ActionCode = T2.ActionCode
								And T3.ActionReasonCode = T2.ActionReasonCode
								And T3.LeaveStatus Not In ('Cancelled','Denied'))
			And T2.BeginDate = (Select max (T4.BeginDate)
								From #TmpLeaveStatusFull T4
								Where	T4.EventId = T.EventId
									And T4.BeginDate <= T.BeginDate
									And T4.LeaveStatus Not In ('Cancelled','Denied')
									And T4.ActionCode = T.ActionCode
									And T4.ActionReasonCode = T.ActionReasonCode
									And Not Exists (Select *
													From #TmpLeaveStatusFull T3
													Where T3.EventId = T4.EventId
														And T3.ActionCode = T4.ActionCode
														And T3.ActionReasonCode = T4.ActionReasonCode
														And T3.LeaveStatus Not In ('Cancelled','Denied')
														And T4.BeginDate = DateAdd (dd,1,T3.EndDate)))
			And T.PeriodId <> T2.PeriodId
		Where T.LeaveStatus Not In ('Cancelled','Denied')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Leave List - Get Current Period Denied Full Leaves
		*******************************************************************/
		Set @varLogMsg = 'Build Leave List - Get Current Period Denied Full Leaves'

		Update T
			Set CurrentLeave = 1
		From #TmpLeaveStatusFull T
		Left Join #TmpLeaveStatusFull T2
			On	T2.EventId = T.EventId
			And	T2.EndDate = DateAdd (dd,-1,T.BeginDate)
			And T2.LeaveStatus In ('Cancelled','Denied')
			And T2.ActionCode = T.ActionCode
			And T2.ActionReasonCode = T.ActionReasonCode
		Where T2.EventId Is Null
			And T.LeaveStatus In ('Cancelled','Denied')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Leave List - Update Continuos Denied Leaves End Date
		*******************************************************************/
		Set @varLogMsg = 'Build Leave List - Update Continuos Denied Leaves End Date'

		Update T
			Set T.EndDate = Case When IsNull (T2.EndDate,T.EndDate) = '3000-12-31' Then Null Else IsNull (T2.EndDate,T.EndDate) End
		From #TmpLeaveStatusFull T
		Left Join #TmpLeaveStatusFull T2
			On T2.EventId = T.EventId
			And T2.BeginDate >= T.BeginDate
			And T2.LeaveStatus In ('Cancelled','Denied')
			And T2.PeriodTypeCode = 'Full'
			And T2.ActionCode = T.ActionCode
			And T2.ActionReasonCode = T.ActionReasonCode
			And Not Exists (Select *
							From #TmpLeaveStatusFull T3
							Where T3.EventId = T2.EventId
								And T3.BeginDate = DateAdd (dd,1,T2.EndDate)
								And T3.ActionCode = T2.ActionCode
								And T3.ActionReasonCode = T2.ActionReasonCode
								And T3.LeaveStatus In ('Cancelled','Denied'))
			And T2.BeginDate = (Select min (T4.BeginDate)
								From #TmpLeaveStatusFull T4
								Where	T4.EventId = T.EventId
									And T4.BeginDate >= T.BeginDate
									And T4.LeaveStatus In ('Cancelled','Denied')
									And T4.ActionCode = T4.ActionCode
									And T4.ActionReasonCode = T4.ActionReasonCode
									And Not Exists (Select *
													From #TmpLeaveStatusFull T3
													Where T3.EventId = T4.EventId
														And T3.ActionCode = T4.ActionCode
														And T3.LeaveStatus In ('Cancelled','Denied')
														And T3.ActionReasonCode = T4.ActionReasonCode
														And T3.BeginDate = DateAdd (dd,1,T4.EndDate)))
		Where T.LeaveStatus In ('Cancelled','Denied')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Leave List - Build Int List
		*******************************************************************/
		Set @varLogMsg = 'Build Leave List - Build Int List'

		Select Distinct
			L.EventID,
			L.PeriodID,
			L.PeriodTypeCode,
			SubString (Max (Right ('0000' + Cast (IsNull (LPPS.PeriodID,1) As VarChar(3)),4) + Case LPPS.ProtectionStatusDescription
				When 'Approved' Then '6'+LPPS.ProtectionStatusDescription
				When 'APPROVED-NON COUNT' Then '5Approved'
				When 'Pending' Then '4'+LPPS.ProtectionStatusDescription
				When 'Cancelled' Then '3'+LPPS.ProtectionStatusDescription
				When 'Denied' Then '2'+LPPS.ProtectionStatusDescription
				When 'Cancelled-Error' Then '1Cancelled'
				Else '4Pending'
			End),6,25) As LeaveStatus,
			Case
				When DateName (dw,DateAdd (dd,1,IA.EndDate)) = 'Saturday' Then DateAdd (dd,3,IA.EndDate)
				When DateName(dw,DateAdd (dd,1,IA.EndDate)) = 'Sunday' Then DateAdd (dd,2,IA.EndDate)
				Else DateAdd (dd,1,IA.EndDate)
			End As ConfirmedRTWDate,
			Cast (IA.BeginDate As Date) As BeginDate,
			Cast (IA.EndDate As Date) As EndDate,
			Cast (IA.BeginDate As Date) As OriginalBeginDate,
			Act.ActionCode,
			Act.ActionReasonCode,
			Act.Cancel,
			1 As CurrentLeave
		Into #TmpLeaveStatusInt
		From DataIOFMLLeave L
		Inner Join DataIOFMLLeaveProtectionStatus LPPS
			On	L.mapJobId = LPPS.mapJobId
			And L.EventID	 = LPPS.EventID
			And L.PeriodID = LPPS.PeriodID
			And L.mapErrorCode Is Null
		Inner Join DataIOFMLRefLeaveProtectionType LPT
			On	L.mapJobId = LPT.mapJobId
			And LPPS.ProtectionTypeID = LPT.ProtectionTypeID
		Inner Join DataIOFMLLeaveIntermittentAbsence IA
			On	IA.mapJobId = L.mapJobId
			And	IA.EventId = L.EventId
			And IA.PeriodId = L.PeriodId
		Inner Join #TmpActions Act
			On Act.EventId = L.EventId
			And Act.PeriodId = L.PeriodId
			And Act.ActionCode Is Not Null
			And Act.RowOrder = 1
		Where L.mapJobID = @intJobID
			And	IsNull (LPT.LongDescription,'') In ('NY State DBL/PFL Combined','NY Paid Family Leave') 
			And L.PeriodTypeCode = 'Int' 
		Group By
			L.EventID,
			L.PeriodID,
			L.PeriodTypeCode,
			IA.BeginDate,
			IA.EndDate,
			Act.ActionCode,
			Act.ActionReasonCode,
			Act.Cancel

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Leave List - Merge Full & Int Leaves
		*******************************************************************/
		Set @varLogMsg = 'Build Leave List - Merge Full & Int Leaves'

		Select
			EventID,
			PeriodID,
			PeriodTypeCode,
			LeaveStatus,
			ConfirmedRTWDate,
			BeginDate,
			EndDate,
			OriginalBeginDate,
			ActionCode,
			ActionReasonCode,
			Cancel,
			CurrentLeave,
			EstimatedEndDateChange
		Into #TmpLeaveStatus
		From #TmpLeaveStatusFull 

		Set @RowCount = @@RowCount

		Create Index Idx On #TmpLeaveStatus (EventID,PeriodID)

		Insert Into #TmpLeaveStatus (
			EventID,
			PeriodID,
			PeriodTypeCode,
			LeaveStatus,
			ConfirmedRTWDate,
			BeginDate,
			EndDate,
			OriginalBeginDate,
			ActionCode,
			ActionReasonCode,
			Cancel,
			CurrentLeave,
			EstimatedEndDateChange)
		Select
			EventID,
			PeriodID,
			PeriodTypeCode,
			LeaveStatus,
			ConfirmedRTWDate,
			BeginDate,
			EndDate,
			OriginalBeginDate,
			ActionCode,
			ActionReasonCode,
			Cancel,
			CurrentLeave,
			0
		From #TmpLeaveStatusInt

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@RowCount + @@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
		
		/******************************************************************
		Build Leave List - Set Action Reason to prior Action Reason when Cancelled
		*******************************************************************/
		Set @varLogMsg = 'Build Leave List - Set Action Reason to prior Action Reason when Cancelled'

		Update TLS
			Set TLS.ActionCode = IsNull (H.Field6,'LOA'),
				TLS.ActionReasonCode = IsNull (H.Field7,'FML')
		from #TmpLeaveStatus TLS
		Left Join ArchiveDataIOGenericFMLAHistory H
			On H.mapJobID = @intJobID
			And H.mapRecordType = 'DT'
			And H.mapDirectionFlag = 0
			And H.mapArchiveBeginLogID <= @iRunLogId
			And H.mapArchiveEndLogID >= @iRunLogId
			And H.keyfield1 = Cast (TLS.EventId As Varchar) + Right ('00' + Cast (TLS.PeriodId As VarChar),2)
			And H.KeyField2 <> 'RFL'
			And H.KeyField3 <> 'UNX'
			And IsNull (H.mapActionCode,'') <> 'T'
		Where TLS.ActionCode = 'zzz'
			And TLS.LeaveStatus = 'Cancelled'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@RowCount + @@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


		/******************************************************************
		Build Leave List - Set Action Reason to prior Action Reason when Denied
		*******************************************************************/
		Set @varLogMsg = 'Build Leave List - Set Action Reason to prior Action Reason when Denied'

		Update TLS
			Set TLS.ActionCode = IsNull (H.ActionCode,'LOA'),
				TLS.ActionReasonCode = IsNull (H.ActionReasonCode,'FML')
		from #TmpLeaveStatus TLS
		Left Join #TmpLastSentRecords H
			On H.keyfield1 = Cast (TLS.EventId As Varchar) + Right ('00' + Cast (TLS.PeriodId As VarChar),2)
			And H.KeyField2 <> 'RFL'
			And H.KeyField3 <> 'UNX'
		Where	TLS.ActionCode = 'zzz'
			And	TLS.LeaveStatus = 'Denied'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@RowCount + @@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Leave List - Set Action Reason to prior Action Reason when blank
		*******************************************************************/
		Set @varLogMsg = 'Build Leave List - Set Action Reason to prior Action Reason when blank'

		Update TLS
			Set TLS.ActionCode = IsNull (TLS2.ActionCode,'LOA'),
				TLS.ActionReasonCode = IsNull (TLS2.ActionReasonCode,'FML')
		from #TmpLeaveStatus TLS
		Left Join #TmpLeaveStatus TLS2
			On	TLS2.EventId = TLS.EventId
			And	TLS2.BeginDate < TLS.BeginDate
			And	TLS2.BeginDate = (Select Max (TLS3.BeginDate)
								From #TmpLeaveStatus TLS3
								Where TLS3.EventId = TLS.EventId
									And	TLS3.BeginDate < TLS.BeginDate)
		Where TLS.ActionCode = 'zzz'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@RowCount + @@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
		
		/******************************************************************
		Save Last Sent RTW date for earlier Leaves
		*******************************************************************/
		Set @varLogMsg = 'Save Last Sent RTW date for earlier Leaves'

		Update TLS
			Set ConfirmedRTWDate = RTW.RTWDate
		From #TmpLeaveStatus TLS
				Left Join #TmpRTW RTW
					On RTW.KeyField1 = Cast (TLS.EventId As Varchar) + Right ('00' + Cast (TLS.PeriodId As VarChar),2)
		Where TLS.BeginDate <> (Select Max (BeginDate)
								From #TmpLeaveStatus TLS2
								Where
										TLS2.EventId = TLS.EventId
									And TLS2.PeriodTypeCode = 'FULL'
									And TLS2.BeginDate <= TLS.ConfirmedRTWDate
									And TLS2.CurrentLeave = 1
									And TLS2.LeaveStatus <> 'DENIED'
									And TLS2.LeaveStatus Not Like 'Cancelled%'
									And TLS2.Cancel <> 'Y')
			And TLS.PeriodTypeCode = 'FULL'
			And TLS.CurrentLeave = 1

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@RowCount + @@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build NPP Days
		*******************************************************************/
		Set @varLogMsg = 'Build NPP Days'

		Select 
			ClaimId,
			BeginDate,
			EndDate
		Into #TmpNPPFull
		From
		(	Select 
				CP.ClaimID,
				CP.BeginDate,
				CP.EndDate
			From DataIOClaimPaymentDetail CP
			Where	CP.mapJobID = @intJobID
				And CP.ComponentCode = 'NPP'
				And CP.BeginRowDate < @dRunDate
				And DateDiff (dd,CP.BeginDate,CP.EndDate) > 30
			Union
			Select 
				CP.ClaimID,
				CP.BeginDate,
				CP.EndDate
			From DataIOComponentPayee CP
			Where	CP.mapJobID = @intJobID
				And CP.ComponentCode = 'NPP'
				And CP.BeginRowDate < @dRunDate
				And DateDiff (dd,CP.BeginDate,CP.EndDate) > 30) As Tmp
/*
		Select
			ClaimID,
			BeginDate As NPPBeginDate,
			EndDate As NPPEndDate
		Into #TmpNpp
		From #TmpNPPFull T1
		Where EndDate = (Select Max (EndDate) From #TmpNPPFull T2
						 Where T2.ClaimID = T1.ClaimID)
*/
		
		Select
			ClaimID,
			Min (BeginDate) As NPPBeginDate,
			EndDate As NPPEndDate
		Into #TmpNpp
		From #TmpNPPFull T1
		Where EndDate = (Select Max (EndDate) From #TmpNPPFull T2
						 Where T2.ClaimID = T1.ClaimID)
		Group By
			ClaimID,
			EndDate
					
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		
		Create Index Idx1 On #TmpNpp (ClaimId)

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/*
		/******************************************************************
		Build NPP Days All
		*******************************************************************/
		Set @varLogMsg = 'Build NPP Days All'

		Select 
			ClaimId,
			BeginDate,
			EndDate
		Into #TmpAllNPPFull
		From
		(	Select 
				CP.ClaimID,
				CP.BeginDate,
				CP.EndDate
			From DataIOClaimPaymentDetail CP
			Where	CP.mapJobID = @intJobID
				And CP.ComponentCode = 'NPP'
				And CP.BeginRowDate < @dRunDate
				And DateDiff (dd,CP.BeginDate,CP.EndDate) <= 30
			Union
			Select 
				CP.ClaimID,
				CP.BeginDate,
				CP.EndDate
			From DataIOComponentPayee CP
			Where	CP.mapJobID = @intJobID
				And CP.ComponentCode = 'NPP'
				And CP.BeginRowDate < @dRunDate
				And DateDiff (dd,CP.BeginDate,CP.EndDate) <= 30) As Tmp

		Select
			ClaimID,
			BeginDate As NPPBeginDate,
			EndDate As NPPEndDate
		Into #TmpAllNPP
		From #TmpAllNPPFull T1
		Where EndDate = (Select Max (EndDate) From #TmpAllNPPFull T2
						 Where T2.ClaimID = T1.ClaimID)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		
		Create Index Idx1 On #TmpAllNPP (ClaimId)

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
*/
		/******************************************************************
		Build Tier List
		*******************************************************************/
		Set @varLogMsg = 'Build Tier List'

		Select
			CPO.ClaimId,
			CPO.AdviceToPayServiceBenefitPercent,
			CPO.BeginDate,
			CPO.EndDate
		Into #TierListReg
		From (	Select
					PYE.ClaimId,
					PYE.ComponentAmount,
					PYE.BeginDate,
					PYE.EndDate,
					Case
						When PYE.ComponentAmount = 0 Then Null
						Else Convert (DECIMAL(10,2),IsNull (PYE.AdviceToPayServiceBenefitPercent,100/(STD.PlanEarningsAmount/PYE.ComponentAmount))) 
					End As AdviceToPayServiceBenefitPercent
				From DataIOComponentPayee PYE
				Left Outer Join DataIOSTDClaimCoverage STD
					On	STD.ClaimId = PYE.ClaimId
					And STD.mapJobId=PYE.mapJobID
				Where	PYE.ComponentCode in ('Bb','Pbb','Rbb')
					And (PYE.BeginDate = (Select Min (PYE2.BeginDate) From DataIOComponentPayee PYE2 Where PYE2.mapJobId = @intJobID And PYE2.ComponentCode in ('Bb','Pbb','Rbb') And PYE2.ClaimId = PYE.ClaimId) or PYE.ClaimId <> 105861253)
					And PYE.mapjobid=@intJobID) As CPO

		Select
			CPO.ClaimId,
			CPO.AdviceToPayServiceBenefitPercent,
			CPO.BeginDate,
			CPO.EndDate
		Into #TierListHst
		From (	Select
					PYE.ClaimId,
					PYE.ComponentAmount,
					PYE.BeginDate,
					PYE.EndDate,
					Case
						When PYE.AdviceToPayServiceBenefitPercent Is Not Null Then PYE.AdviceToPayServiceBenefitPercent
						When PYE.ComponentAmount = 0 Then Null
						When 100/(STD.PlanEarningsAmount/PYE.ComponentAmount) < 1 Then 0.00
						Else Convert (DECIMAL(10,2),100/(STD.PlanEarningsAmount/PYE.ComponentAmount))
					End As AdviceToPayServiceBenefitPercent
				From DataIOComponentPayeeHST PYE
				Left Outer Join DataIOSTDClaimCoverage STD
					On	STD.ClaimId = PYE.ClaimId
					And STD.mapJobId=PYE.mapJobID
				Where	PYE.componentcode in ('Bb','Pbb','Rbb')
					and PYE.mapjobid=@intJobID) AS CPO
		Left Join #TierListReg TL						  
			On TL.ClaimId = CPO.ClaimId
			And TL.AdviceToPayServiceBenefitPercent = CPO.AdviceToPayServiceBenefitPercent
		Where TL.ClaimId Is Null
		
		Select
			CPO.ClaimId,
			CPO.AdviceToPayServiceBenefitPercent,
			CPO.BeginDate,
			CPO.EndDate,
			Dense_Rank() Over (Partition By CPO.ClaimId Order By CPO.AdviceToPayServiceBenefitPercent Desc) As PercentageDesc
		Into #TierList
		From (Select
			ClaimId,
			AdviceToPayServiceBenefitPercent,
			BeginDate,
			EndDate
		From #TierListReg H
		Where H.BeginDate = (Select Max (H2.BeginDate) From #TierListReg H2 Where H2.ClaimId = H.ClaimId And IsNull (H2.AdviceToPayServiceBenefitPercent,0.00) = IsNull (H.AdviceToPayServiceBenefitPercent,0.00))
			And H.EndDate = (Select Max (H2.EndDate) From #TierListReg H2 Where H2.ClaimId = H.ClaimId And  IsNull (H2.AdviceToPayServiceBenefitPercent,0.00) = IsNull (H.AdviceToPayServiceBenefitPercent,0.00) And H2.BeginDate = (Select Max (H3.BeginDate) From #TierListReg H3 Where H3.ClaimId = H.ClaimId And IsNull (H3.AdviceToPayServiceBenefitPercent,0.00) = IsNull (H.AdviceToPayServiceBenefitPercent,0.00)))

		Union
		Select
			ClaimId,
			AdviceToPayServiceBenefitPercent,
			BeginDate,
			EndDate
		From #TierListHst H
		Where H.BeginDate = (Select Max (H2.BeginDate) From #TierListHst H2 Where H2.ClaimId = H.ClaimId)
			And H.EndDate = (Select Max (H2.EndDate) From #TierListHst H2 Where H2.ClaimId = H.ClaimId And H2.BeginDate = (Select Max (H3.BeginDate) From #TierListHst H3 Where H3.ClaimId = H.ClaimId))) As CPO

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Create Index Idx1 On #TierList (ClaimId)

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Certify Through Dates
		*******************************************************************/
		Set @varLogMsg = 'Build Certify Through Dates'

		Select Distinct
			C.ClaimId,
			Case
				When Lv.EventId Is Null Then CLI.DisabilityCertifyEndDate
				When IsNull (Lv.EndDate,'3000-12-31') = '3000-12-31' Then DateAdd (dd,30,Lv.BeginDate)
				Else Lv.EndDate
			End As DisabilityCertifyEndDate
		Into #TmpCertThrough1
		From DataIOClaim C
		Inner Join DataIOClaimantInfo CLI
			On	CLI.SubscriberID = C.SubscriberID
			And CLI.ClaimID = C.ClaimID
			And CLI.mapJobID = C.mapJobID
		Left Join DataIOFMLEventSTDClaim STD
			On	STD.mapJobID = C.mapJobId
			And	STD.ClaimId = C.ClaimId
			And STD.CreateDate= (Select MAX (CreateDate)
								From DataIOFmlEventSTDClaim STD2
								Where	STD.mapJobID = STD2.mapJobID  
									And STD.ClaimID = STD2.ClaimID)
		Left Join #TmpLTDClaims LTD
			On LTD.ClaimId = C.ClaimId
		Left Join DataIOFMLEvent Ev
			On	Ev.mapJobId = C.mapJobId
		And	Ev.EventID = IsNull (STD.EventID,LTD.EventId)
		Left Join DataIOClaimStatus CS
						On CS.mapJobId= STD.mapJobId
						And CS.ClaimId = STD.ClaimId
						And CS.BeginRowDate <= @dRunDate
						And CS.EndRowDate >= @dRunDate
		Left Join DataIOFMLLEave Lv
			On	Lv.mapJobID = Ev.mapJobID
			And Lv.EventID = Ev.EventID
			And lv.PeriodTypeCode = 'Full'
			And	(	Lv.CurrentStatus = 'PENDING'
				 or (	Lv.CurrentStatus = 'Approved'
						And Not (CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode <>'PAYINP')))
			And Case When IsNull (Lv.EndDate,'3000-12-31') = '3000-12-31' Then DateAdd (dd,30,Lv.BeginDate) Else Lv.EndDate End > CLI.DisabilityCertifyEndDate
		Where C.mapJobId = @intJobID

		Select
			ClaimId,
			DisabilityCertifyEndDate,
			Dense_Rank() Over (Partition By ClaimId Order By DisabilityCertifyEndDate Desc) As RowOrder
		Into #TmpCertThrough2
		From #TmpCertThrough1 T

		Select
			ClaimId,
			DisabilityCertifyEndDate
		Into #TmpCertThrough
		From  #TmpCertThrough2
		Where RowOrder = 1

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Create Index Idx1 On #TmpCertThrough (ClaimId)

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Write Detail Records - Leaves
		*******************************************************************/
		Set @varLogMsg = 'Write Detail Records - Leaves'

		Insert Into DataIOGenericFMLA (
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
			Field20,
			Field31,
			Field49)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DT',																													-- mapRecordType
			Null,																													-- mapActionCode
			Null,																													-- mapErrorCode
			Cast (Ev.EventId As Varchar) + Right ('00' + Cast (Lv.PeriodId As VarChar),2),											-- KeyField1
			TLS.ActionCode,																											-- KeyField2
			Case
				When TLS.PeriodTypeCode = 'INT' Then TLS.ActionReasonCode + Convert (Varchar,TLS.BeginDate,112) 
				Else TLS.ActionReasonCode
			End,																													-- KeyField3
			'D',																													-- Record Type',
			RTrim (IsNull (TCSDemo.EmployeeID,Emp.EmployeeID)),																		-- Employee ID',
			dbo.mapProperCase (Rtrim (Rtrim (Emp.LastName) + ', ' + Rtrim (Emp.FirstName) + ' ' + Left (Emp.MiddleName,1))),		-- Employee Name',
			'000000000',																											-- Social Security Number',
			Replace (Convert(VarChar(10), TLS.BeginDate, 101),'/',''),																-- Original Leave Start Date',
			TLS.ActionCode,																											-- 'Action Code',
			TLS.ActionReasonCode,																									-- 'Action Reason Code',
			Replace (Convert(VarChar(10), DateAdd (dd,1,TLS.EndDate), 101),'/',''),													-- 'Expected Return to Work Date',
			Null,																													-- 'Actual Return to Work Date',
			'N',																													-- 'Correction Indicator',
			Case
				When TLS.LeaveStatus = 'DENIED' Then 'Y' 
				When TLS.LeaveStatus Like 'Cancelled%' Then 'Y' 
				When Ev.ClosedReasonCode = 'HIST' Then 'Y'
				When IsNull (Ev.CoverageType,'') = 'DBLTT' Then 'Y'
				When TLS.Cancel = 'Y' Then 'Y'
				When Ev.OpenLeaveIndicatorCode = 'C' And IsNull (Ev.ClosedReasonCode,'') In ('DEN','ERROR','CANC') Then 'Y'
				Else 'N'
			End,																													-- 'Cancelation Indicator',
			Replace (Convert(VarChar(10), TLS.OriginalBeginDate, 101),'/',''),														-- 'Action/Reason Effective Date',
			Ev.EventId,																												-- 'Case Number',
			Null,																													-- 'Category Minor',
			Null,																													-- 'Original Start Date',
			Case
				When TCSDemo.WorkStateProvince In ('CA', 'NJ', 'HI', 'RI') Then TCSDemo.WorkStateProvince 
			End,																													-- ' Work State'
			Emp.TaxPayerID,
			'L',
			IsNull (TLS.EstimatedEndDateChange,0),
			@varLogMsg
		From DataIOFMLEvent Ev
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Ev.mapJobID
			And	Emp.PartyID = Ev.EmployeePartyID
		Inner Join #TmpLeaveStatus TLS
			On	TLS.EventId = Ev.EventId
			And	TLS.CurrentLeave = 1
		Inner Join DataIOFMLLEave Lv
			On	Lv.mapJobId = Ev.mapJobId
			And	Lv.EventID = TLS.EventID
			And	Lv.PeriodId = TLS.PeriodId
		Left Outer Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = Ev.mapJobId
			And CL.ClassificationID = Lv.ClassificationID
		Left Join DataIOTCSDemo TCSDemo
			On	TCSDemo.mapJobID = Emp.mapJobId
			And	TCSDemo.EmployeeTaxpayerID = Emp.TaxPayerID
		Left Join (
					Select STD.EventId
					From DataIOFMLEventSTDClaim STD
					Inner Join DataIOClaimStatus CS
						On CS.mapJobId= STD.mapJobId
						And CS.ClaimId = STD.ClaimId
						And CS.BeginRowDate <= @dRunDate
						And CS.EndRowDate >= @dRunDate
						And Not (CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode <>'PAYINP')
						And CS.BeginRowDate = (Select Max (CS2.BeginRowDate)
											From DataIOClaimStatus CS2
											Where	CS2.ClaimId = STD.ClaimId
												And	CS2.mapJobId = STD.mapJobID
												And Not (CS2.ClaimStatusEventCode = 'CL' And CS2.ClaimStatusTypeCode <>'PAYINP')
												And Cast (CS2.BeginRowDate As Date)<= @dRunDate
												And Cast (CS2.EndRowDate As Date)>= @dRunDate)

				Where STD.mapJobID = @intJobID
				And STD.ClaimId <> 0
				Group By STD.EventId) CS
		On CS.EVentId = Ev.EventId
		Left Join (
					Select STD.EventId
					From #TmpLTDClaimsALL STD
					Inner Join DataIOClaimStatus CS
						On CS.mapJobId= @intJobID
						And CS.ClaimId = STD.ClaimId
						And CS.BeginRowDate <= @dRunDate
						And CS.EndRowDate >= @dRunDate
						And Not (CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode <>'PAYINP')
						And CS.BeginRowDate = (Select Max (CS2.BeginRowDate)
											From DataIOClaimStatus CS2
											Where	CS2.ClaimId = STD.ClaimId
												And	CS2.mapJobId =@intJobID
												And Not (CS2.ClaimStatusEventCode = 'CL' And CS2.ClaimStatusTypeCode <>'PAYINP')
												And Cast (CS2.BeginRowDate As Date)<= @dRunDate
												And Cast (CS2.EndRowDate As Date)>= @dRunDate)
				Group By STD.EventId) CSLTD
			On CSLTD.EVentId = Ev.EventId
		Left join #TmpLastSentRecords H
			On	h.keyfield1 = Cast (Ev.EventId As Varchar) + Right ('00' + Cast (Lv.PeriodId As VarChar),2)
			And h.keyfield2 =TLS.ActionCode
			And h.keyfield3 =Case
								When TLS.PeriodTypeCode = 'INT' Then TLS.ActionReasonCode + Convert (Varchar,TLS.BeginDate,112) 
								Else TLS.ActionReasonCode
							End
		Inner Join #TmpRTWDates RTW
			On RTW.EventId = Ev.EventId
		Where Ev.mapJobId = @intJobID
			And DateDiff (dd,@dRunDate,IsNull (DateAdd(dd,1,Ev.LastWorkDate),DateAdd(dd,-1,TLS.BeginDate))) <= 10
			And (
				   (	CS.EventId Is Null
					And CSLTD.EventId Is Null )
				 or h.keyfield1 is Not Null
				 or (TLS.ActionReasonCode = 'WRC' And TLS.LeaveStatus <> 'PENDING'))
			And Not (TLS.ActionReasonCode = 'WRC' And TLS.LeaveStatus = 'PENDING')
			And	(	  Ev.OpenLeaveIndicatorCode = 'O'
				 or (   Ev.OpenLeaveIndicatorCode = 'C'
					 And IsNull (ClosedReasonCode,'') In ('ERROR','DEN','CANC'))
				 or TLS.LeaveStatus = 'DENIED'
or (ev.eventid = 16278294
	and tls.periodid = 02)
or h.keyfield1 is Not Null
				 or RTW.ConfirmedRTWDate Is Not Null)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Write Detail Records - Leaves RFL
		*******************************************************************/
		Set @varLogMsg = 'Write Detail Records - Leaves RFL'

		Insert Into DataIOGenericFMLA (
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
			Field20,
			Field60,
			Field49)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DT',																													-- mapRecordType
			Null,																													-- mapActionCode
			Null,																													-- mapErrorCode
			Cast (Ev.EventId As Varchar) + Right ('00' + Cast (Lv.PeriodId As VarChar),2),											-- KeyField1
			'RFL',																													-- KeyField2
			Case
				When TLS.PeriodTypeCode = 'INT' Then TLS.ActionReasonCode + Convert (Varchar,TLS.BeginDate,112) 
				Else TLS.ActionReasonCode
			End,																													-- KeyField3
			'D',																													-- Record Type',
			RTrim (IsNull (TCSDemo.EmployeeID,Emp.EmployeeID)),																		-- Employee ID',
			dbo.mapProperCase (Rtrim (Rtrim (Emp.LastName) + ', ' + Rtrim (Emp.FirstName) + ' ' + Left (Emp.MiddleName,1))),		-- Employee Name',
			'000000000',																											-- Social Security Number',
			Replace (Convert(VarChar(10), TLS.BeginDate, 101),'/',''),																-- Original Leave Start Date',
			'RFL',																													-- 'Action Code',
			TLS.ActionReasonCode,																									-- 'Action Reason Code',
			Replace (Convert(VarChar(10), DateAdd (dd,1,TLS.EndDate), 101),'/',''),													-- 'Expected Return to Work Date',
			Replace (Convert(VarChar(10), TLS.ConfirmedRTWDate, 101),'/',''),														-- 'Actual Return to Work Date',
			'N',																													-- 'Correction Indicator',
			Case
				When TLS.LeaveStatus = 'DENIED' Then 'Y' 
				When TLS.LeaveStatus Like 'Cancelled%' Then 'Y' 
				When Ev.ClosedReasonCode = 'HIST' Then 'Y'
				When IsNull (Ev.CoverageType,'') = 'DBLTT' Then 'Y'
				When TLS.Cancel = 'Y' Then 'Y'
				When Ev.OpenLeaveIndicatorCode = 'C' And IsNull (Ev.ClosedReasonCode,'') In ('DEN','ERROR','CANC') Then 'Y'
				Else 'N'
			End,																													-- 'Cancelation Indicator',
			Replace (Convert(VarChar(10),IsNull (Cast (TLS.ConfirmedRTWDate As Date),IsNull (DateAdd (dd,1,TLS.EndDate),Cast (TLS.OriginalBeginDate As Date))),101),'/',''),		-- 'Action/Reason Effective Date',
			Ev.EventId,																												-- 'Case Number',
			Null,																													-- 'Category Minor',
			Null,																													-- 'Original Start Date',
			Case
				When TCSDemo.WorkStateProvince In ('CA', 'NJ', 'HI', 'RI') Then TCSDemo.WorkStateProvince 
			End,																													-- ' Work State'
			Emp.TaxPayerID,
			'L',
			Replace (Convert(VarChar(10),IsNull (DateAdd (dd,1,TLS.EndDate),Cast (TLS.OriginalBeginDate As Date)),101),'/',''),		-- 'Action/Reason Effective Date',
			@varLogMsg
		From DataIOFMLEvent Ev
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Ev.mapJobID
			And	Emp.PartyID = Ev.EmployeePartyID
		Inner Join #TmpLeaveStatus TLS
			On	TLS.EventId = Ev.EventId
			And	TLS.CurrentLeave = 1
		Inner Join DataIOFMLLEave Lv
			On	Lv.mapJobId = Ev.mapJobId
			And	Lv.EventID = TLS.EventID
			And	Lv.PeriodId = TLS.PeriodId
		Left Outer Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = Ev.mapJobId
			And CL.ClassificationID = Lv.ClassificationID
		Left Join DataIOTCSDemo TCSDemo
			On	TCSDemo.mapJobID = Emp.mapJobId
			And	TCSDemo.EmployeeTaxpayerID = Emp.TaxPayerID
		Left Join (
					Select STD.EventId
					From DataIOFMLEventSTDClaim STD
					Inner Join DataIOClaimStatus CS
						On CS.mapJobId= STD.mapJobId
						And CS.ClaimId = STD.ClaimId
						And CS.BeginRowDate <= @dRunDate
						And CS.EndRowDate >= @dRunDate
						And Not (CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode <>'PAYINP')
						And CS.BeginRowDate = (Select Max (CS2.BeginRowDate)
											From DataIOClaimStatus CS2
											Where	CS2.ClaimId = STD.ClaimId
												And	CS2.mapJobId = STD.mapJobID
												And Not (CS2.ClaimStatusEventCode = 'CL' And CS2.ClaimStatusTypeCode <>'PAYINP')
												And Cast (CS2.BeginRowDate As Date)<= @dRunDate
												And Cast (CS2.EndRowDate As Date)>= @dRunDate)

				Where STD.mapJobID = @intJobID
				And STD.ClaimId <> 0
				Group By STD.EventId) CS
		On CS.EVentId = Ev.EventId
		Left Join (
					Select STD.EventId
					From #TmpLTDClaimsALL STD
					Inner Join DataIOClaimStatus CS
						On CS.mapJobId= @intJobID
						And CS.ClaimId = STD.ClaimId
						And CS.BeginRowDate <= @dRunDate
						And CS.EndRowDate >= @dRunDate
						And Not (CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode <>'PAYINP')
						And CS.BeginRowDate = (Select Max (CS2.BeginRowDate)
											From DataIOClaimStatus CS2
											Where	CS2.ClaimId = STD.ClaimId
												And	CS2.mapJobId =@intJobID
												And Not (CS2.ClaimStatusEventCode = 'CL' And CS2.ClaimStatusTypeCode <>'PAYINP')
												And Cast (CS2.BeginRowDate As Date)<= @dRunDate
												And Cast (CS2.EndRowDate As Date)>= @dRunDate)
				Group By STD.EventId) CSLTD
			On CSLTD.EVentId = Ev.EventId
		Left join #TmpLastSentRecords H
			On	h.keyfield1 = Cast (Ev.EventId As Varchar) + Right ('00' + Cast (Lv.PeriodId As VarChar),2)
			And h.keyfield2 =TLS.ActionCode
			And h.keyfield3 =Case
								When TLS.PeriodTypeCode = 'INT' Then TLS.ActionReasonCode + Convert (Varchar,TLS.BeginDate,112) 
								Else TLS.ActionReasonCode
							End
		Where Ev.mapJobId = @intJobID
			And DateDiff (dd,@dRunDate,IsNull (DateAdd(dd,1,Ev.LastWorkDate),DateAdd(dd,-1,TLS.BeginDate))) <= 10
			And (  (	CS.EventId Is Null
					And CSLTD.EventId Is Null)
				 or h.keyfield1 is Not Null
				 or (TLS.ActionReasonCode = 'WRC' And TLS.LeaveStatus <> 'PENDING'))
			And Not (TLS.ActionReasonCode = 'WRC' And TLS.LeaveStatus = 'PENDING')
			And (   TLS.ConfirmedRTWDate Is Not Null
				 or (TLS.ConfirmedRTWDate Is Null And Ev.OpenLeaveIndicatorCode = 'C')
				 or Not (TLS.ConfirmedRTWDate Is Not Null And Ev.OpenLeaveIndicatorCode = 'C'))
			And (	TLS.EndDate Is Not Null
				 or	Case
						When TLS.LeaveStatus = 'DENIED' Then 'Y' 
						When TLS.LeaveStatus Like 'Cancelled%' Then 'Y' 
						When Ev.ClosedReasonCode = 'HIST' Then 'Y'
						When TLS.Cancel = 'Y' Then 'Y'
						When Ev.OpenLeaveIndicatorCode = 'C' And IsNull (Ev.ClosedReasonCode,'') In ('DEN','ERROR','CANC') Then 'Y'
						Else 'N'
					End = 'Y')

		
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Write Detail Records - Leaves UNX
		*******************************************************************/
		Set @varLogMsg = 'Write Detail Records - Leaves UNX'

		Insert Into DataIOGenericFMLA (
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
			Field20,
			Field49)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DT',																													-- mapRecordType
			Null,																													-- mapActionCode
			Null,																													-- mapErrorCode
			Cast (Ev.EventId As Varchar) + Right ('00' + Cast (Lv.PeriodId As VarChar),2),											-- KeyField1
			'LOA',																													-- KeyField2
			Case
				When TLS.PeriodTypeCode = 'INT' Then 'UNX' + Convert (Varchar,TLS.BeginDate,112) 
				Else 'UNX'
			End,																													-- KeyField3
			'D',																													-- Record Type',
			RTrim (IsNull (TCSDemo.EmployeeID,Emp.EmployeeID)),																		-- Employee ID',
			dbo.mapProperCase (Rtrim (Rtrim (Emp.LastName) + ', ' + Rtrim (Emp.FirstName) + ' ' + Left (Emp.MiddleName,1))),		-- Employee Name',
			'000000000',																											-- Social Security Number',
			Replace (Convert(VarChar(10), TLS.BeginDate, 101),'/',''),																-- Original Leave Start Date',
			'LOA',																													-- 'Action Code',
			'UNX',																													-- 'Action Reason Code',
			Case
				When TLS.LeaveStatus = 'DENIED' Then Replace (Convert(VarChar(10), IsNull (DateAdd (dd,1,TLS.EndDate),DateAdd (dd,30,TLS.BeginDate)), 101),'/','')
				Else Replace (Convert(VarChar(10), DateAdd (dd,1,TLS.EndDate), 101),'/','')
			End,																													-- 'Expected Return to Work Date',
			Null,																													-- 'Actual Return to Work Date',
			'N',																													-- 'Correction Indicator',
			Case
				When DRFL.Keyfield1 Is Not Null Then 'Y'
				When TLS.ConfirmedRTWDate Is Not Null Then 'Y'
				When TLS.LeaveStatus Like 'Cancelled%' Then 'Y' 
				When Ev.ClosedReasonCode = 'HIST' Then 'Y'
				When TLS.Cancel = 'Y' Then 'Y'
				When IsNull (Ev.CoverageType,'') = 'DBLTT' Then 'Y'
				When TLS.LeaveStatus = 'DENIED' Then 'N'
				When Ev.OpenLeaveIndicatorCode = 'C' And IsNull (Ev.ClosedReasonCode,'') In ('DEN','ERROR','CANC') Then 'Y'
				When IsNull (TLS.EstimatedEndDateChange,0) = 1 and DPLA.KeyField1 Is Not Null Then 'Y'
				Else 'N'
			End,																													-- 'Cancellation Indicator',
			Case 	
				When TLS.LeaveStatus = 'DENIED' And Ev.EventId <> 16191693 Then Replace (Convert(VarChar(10), TLS.OriginalBeginDate, 101),'/','')
				Else Replace (Convert(VarChar(10), IsNull (DateAdd (dd,1,TLS.EndDate),Cast (TLS.OriginalBeginDate As Date)), 101),'/','')
			End,																													-- 'Action/Reason Effective Date',
			Ev.EventId,																												-- 'Case Number',
			Null,																													-- 'Category Minor',
			Null,																													-- 'Original Start Date',
			Case
				When TCSDemo.WorkStateProvince In ('CA', 'NJ', 'HI', 'RI') Then TCSDemo.WorkStateProvince 
			End,																													-- ' Work State'
			Emp.TaxPayerID,
			'L',
			@varLogMsg
		From DataIOFMLEvent Ev
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Ev.mapJobID
			And	Emp.PartyID = Ev.EmployeePartyID
		Inner Join #TmpLeaveStatus TLS
			On	TLS.EventId = Ev.EventId
			And	TLS.CurrentLeave = 1
		Inner Join DataIOFMLLEave Lv
			On	Lv.mapJobId = Ev.mapJobId
			And	Lv.EventID = TLS.EventID
			And	Lv.PeriodId = TLS.PeriodId
		Left Outer Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = Ev.mapJobId
			And CL.ClassificationID = Lv.ClassificationID
		Left Join DataIOTCSDemo TCSDemo
			On	TCSDemo.mapJobID = Emp.mapJobId
			And	TCSDemo.EmployeeTaxpayerID = Emp.TaxPayerID
		Left Join (
					Select STD.EventId
					From DataIOFMLEventSTDClaim STD
					Inner Join DataIOClaimStatus CS
						On CS.mapJobId= STD.mapJobId
						And CS.ClaimId = STD.ClaimId
						And CS.BeginRowDate <= @dRunDate
						And CS.EndRowDate >= @dRunDate
						And Not (CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode <>'PAYINP')
						And CS.BeginRowDate = (Select Max (CS2.BeginRowDate)
											From DataIOClaimStatus CS2
											Where	CS2.ClaimId = STD.ClaimId
												And	CS2.mapJobId = STD.mapJobID
												And Not (CS2.ClaimStatusEventCode = 'CL' And CS2.ClaimStatusTypeCode <>'PAYINP')
												And Cast (CS2.BeginRowDate As Date)<= @dRunDate
												And Cast (CS2.EndRowDate As Date)>= @dRunDate)

				Where STD.mapJobID = @intJobID
				And STD.ClaimId <> 0
				Group By STD.EventId) CS
		On CS.EVentId = Ev.EventId
		Left Join (
					Select STD.EventId
					From #TmpLTDClaimsALL STD
					Inner Join DataIOClaimStatus CS
						On CS.mapJobId= @intJobID
						And CS.ClaimId = STD.ClaimId
						And CS.BeginRowDate <= @dRunDate
						And CS.EndRowDate >= @dRunDate
						And Not (CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode <>'PAYINP')
						And CS.BeginRowDate = (Select Max (CS2.BeginRowDate)
											From DataIOClaimStatus CS2
											Where	CS2.ClaimId = STD.ClaimId
												And	CS2.mapJobId =@intJobID
												And Not (CS2.ClaimStatusEventCode = 'CL' And CS2.ClaimStatusTypeCode <>'PAYINP')
												And Cast (CS2.BeginRowDate As Date)<= @dRunDate
												And Cast (CS2.EndRowDate As Date)>= @dRunDate)
				Group By STD.EventId) CSLTD
		On CSLTD.EVentId = Ev.EventId
		Left Join DataIOGenericFMLA DRFL
			On	DRFL.mapJobId = Ev.mapJobId
			And DRFL.mapRecordType = 'DT'
			And Left (DRFL.Keyfield1,8) = Ev.EventId
			And DRFL.KeyField2 = 'RFL'
			And DRFL.Field9 = Replace (Convert(VarChar(10), DateAdd (dd,1,TLS.EndDate), 101),'/','')
		Left join #TmpLastSentRecords H
			On	h.keyfield1 = Cast (Ev.EventId As Varchar) + Right ('00' + Cast (Lv.PeriodId As VarChar),2)
			And h.keyfield2 =TLS.ActionCode
			And h.keyfield3 =Case
								When TLS.PeriodTypeCode = 'INT' Then TLS.ActionReasonCode + Convert (Varchar,TLS.BeginDate,112) 
								Else TLS.ActionReasonCode
							End
		Left Join DataIOGenericFMLA DCurr
			On	DCurr.mapJobId = Ev.mapJobId
			And	DCurr.mapRecordType = 'DT'
			And DCurr.mapDirectionFlag = 0
			And DCurr.KeyField1 = Cast (Ev.EventId As Varchar) + Right ('00' + Cast (Lv.PeriodId As VarChar),2)
			And DCurr.KeyField2 = 'LOA'
			And DCurr.KeyField3 =	Case
										When TLS.PeriodTypeCode = 'INT' Then 'UNX' + Convert (Varchar,TLS.BeginDate,112) 
										Else 'UNX'
									End
		Left Join DataIOGenericFMLA DPLA
			On	DPLA.mapJobId = Lv.mapJobId
			And DPLA.mapRecordType = 'DT'
			And DPLA.Keyfield1 = Cast (Ev.EventId As Varchar) + Right ('00' + Cast (Lv.PeriodId As VarChar),2)
			And DPLA.KeyField2 = 'PLA' 
		Where Ev.mapJobId = @intJobID
			And DateDiff (dd,@dRunDate,IsNull (DateAdd(dd,1,Ev.LastWorkDate),DateAdd(dd,-1,TLS.BeginDate))) <= 10
			And ((	CS.EventId Is Null
					And CSLTD.EventId Is Null )
				 or h.keyfield1 is Not Null
				 or (TLS.ActionReasonCode = 'WRC' And TLS.LeaveStatus <> 'PENDING'))
			And Not (TLS.ActionReasonCode = 'WRC' And TLS.LeaveStatus = 'PENDING')
			And (  TLS.EndDate Is Not Null
				or TLS.LeaveStatus = 'DENIED'
				or (Ev.OpenLeaveIndicatorCode = 'C' And IsNull (Ev.ClosedReasonCode,'') In ('DEN','ERROR','CANC')))
			And DCurr.KeyField1 Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Write Detail Records - Leave RFL UNX - Following Leave
		*************************************************************************/	
		Set @varLogMsg = 'Write Detail Records - Leave RFL UNX - Following Leave'

		Select *
		Into #TmpDataIOGenericFMLA
		From DataIOGenericFMLA DUNX
		Where mapJobId = @intJobID
			And	mapRecordType = 'DT'
			And mapDirectionFlag = 0

		Create Index Idx1 On #TmpDataIOGenericFMLA
			(mapJobId,
			mapRecordType,
			mapDirectionFlag,
			Keyfield1,
			Field6,
			Field7)

		Insert Into DataIOGenericFMLA (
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
			Field20,
			Field49)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DT',																													-- mapRecordType
			Null,																													-- mapActionCode
			Null,																													-- mapErrorCode
			D.KeyField1,																											-- KeyField1
			'RFL',																													-- KeyField2
			D.KeyField3,																											-- KeyField3
			D.Field1,																												-- Record Type',
			RTrim (D.Field2),																										-- Employee ID'
			RTrim (D.Field3),																										-- Employee Name',
			D.Field4,																												-- Social Security Number',
			D.Field5,																												-- Original Leave Start Date',
			'RFL',																													-- 'Action Code',
			D.Field7,																												-- 'Action Reason Code',
			DUNX.Field8,																											-- 'Expected Return to Work Date',
			Null,																													-- 'Actual Return to Work Date',
			'N',																													-- 'Correction Indicator',
			D.Field11,																												-- 'Cancelation Indicator',
			Replace (Convert(VarChar(10), Cast (Stuff (stuff(DLOA.Field5,3,0,'/'),6,0,'/') As Date), 101),'/',''),					-- 'Action/Reason Effective Date',
			D.Field13,																												-- 'Case Number',
			D.Field14,																												-- 'Category Minor',
			D.Field15,																												-- 'Original Start Date',
			D.Field16,																												-- 'Work State'
			D.Field17,
			D.Field20,
			@varLogMsg
		From DataIOGenericFMLA D
		Inner Join #TmpDataIOGenericFMLA DUNX
			On	DUNX.mapJobId = @intJobID
			And	DUNX.mapRecordType = 'DT'
			And DUNX.mapDirectionFlag = 0
			And DUNX.Keyfield1 = D.KeyField1
			And	DUNX.Field6 = 'LOA'
			And DUNX.Field7 = 'UNX'
			And Cast (Stuff (stuff(DUNX.Field8,3,0,'/'),6,0,'/') As Date) = (	Select Max (Cast (Stuff (stuff(DUNX2.Field8,3,0,'/'),6,0,'/') As Date) )
																				From #TmpDataIOGenericFMLA DUNX2
																				Where	DUNX2.mapJobId = @intJobID
																					And	DUNX2.mapRecordType = 'DT'
																					And DUNX2.mapDirectionFlag = 0
																					And DUNX2.Keyfield1 = DUNX.KeyField1
																					And	DUNX2.Field6 = 'LOA'
																					And DUNX2.Field7 = 'UNX')
		Inner Join #TmpDataIOGenericFMLA DLOA
			On	DLOA.mapJobId = @intJobID
			And	DLOA.mapRecordType = 'DT'
			And DLOA.mapDirectionFlag = 0
--			And	DLOA.Field2 = D.Field2
			And	Left (DLOA.keyfield1,8) = Left (D.keyfield1,8)
			And DLOA.Field6 <> 'RFL'
			And DLOA.Field7 <> 'UNX'
			And DLOA.Field20 = 'L'
			And Cast (Stuff (stuff(DLOA.Field5,3,0,'/'),6,0,'/') As Date) > Cast (Stuff (stuff(D.Field12,3,0,'/'),6,0,'/') As Date)
			And Cast (Stuff (stuff(DLOA.Field5,3,0,'/'),6,0,'/') As Date) = (	Select Min (Cast (Stuff (stuff(DLOA2.Field5,3,0,'/'),6,0,'/') As Date) )
																				From #TmpDataIOGenericFMLA DLOA2
																				Where	DLOA2.mapJobId = @intJobID
																					And	DLOA2.mapRecordType = 'DT'
																					And DLOA2.mapDirectionFlag = 0
																					And	Left (DLOA2.keyfield1,8) = Left (D.keyfield1,8)
																					And DLOA2.Field6 <> 'RFL'
																					And DLOA2.Field7 <> 'UNX'
																					And Cast (Stuff (stuff(DLOA2.Field5,3,0,'/'),6,0,'/') As Date) > Cast (Stuff (stuff(D.Field12,3,0,'/'),6,0,'/') As Date))
		Left Join #TmpDataIOGenericFMLA DCurr
			On	DCurr.mapJobId = D.mapJobId
			And	DCurr.mapRecordType = D.mapRecordType
			And DCurr.mapDirectionFlag = D.mapDirectionFlag
			And DCurr.KeyField1 = D.KeyField1
			And DCurr.KeyField2 = 'RFL'
			And DCurr.KeyField3 = D.KeyField3
		Where D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field6 <> 'RFL'
			And D.Field7 = 'UNX'
			And D.Field20 = 'L'
			And DCurr.KeyField1 Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Write Detail Records - Leaves STP
		*******************************************************************/
		Set @varLogMsg = 'Write Detail Records - Leaves STP'

		Select *
		Into #TmpDataIOGenericFMLASTP
		From DataIOGenericFMLA 
		Where mapJobId = @intJobID
			And	mapRecordType = 'DT'
			And mapDirectionFlag = 0

		Insert Into DataIOGenericFMLA (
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
			Field20,
			Field49)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DT',																													-- mapRecordType
			Null,																													-- mapActionCode
			Null,																													-- mapErrorCode
			D.KeyField1,																											-- KeyField1
			'LOA',																													-- KeyField2
			'STP',																													-- KeyField3
			D.Field1,																												-- Record Type',
			RTrim (D.Field2),																										-- Employee ID'
			RTrim (D.Field3),																										-- Employee Name',
			D.Field4,																												-- Social Security Number',
			D.Field5,																												-- Original Leave Start Date',
			'LOA',																													-- 'Action Code',
			'STP',																													-- 'Action Reason Code',
			D.Field8,																												-- 'Expected Return to Work Date',
			Null,																													-- 'Actual Return to Work Date',
			'N',																													-- 'Correction Indicator',
			Case
				When IsNull (DPLA.Field31,0) = 0 Then 'Y'
				When Cast (Stuff (stuff(D.Field8,3,0,'/'),6,0,'/') As Date) > @dRunDate Then 'Y'
--				When D.Field9 Is Not Null Then 'Y'
				When DPLA.Field11 = 'Y' Then 'Y'
				Else 'N'
			End,																													-- 'Cancellation Indicator',
			IsNull (D.Field9,D.Field8),																								-- 'Action/Reason Effective Date',
--			D.Field12,																												-- 'Action/Reason Effective Date',
			D.Field13,																												-- 'Case Number',
			D.Field14,																												-- 'Category Minor',
			D.Field15,																												-- 'Original Start Date',
			D.Field16,																												-- 'Work State'
			D.Field17,
			D.Field20,
			@varLogMsg
		From DataIOGenericFMLA D
		Inner Join DataIOGenericFMLA DPLA
			On	DPLA.mapJobId = D.mapJobId
			And DPLA.mapRecordType = 'DT'
			And DPLA.Keyfield1 = D.Keyfield1
			And DPLA.KeyField2 = 'PLA' 
			And DPLA.Keyfield3 = D.Keyfield3
		Where D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field6 = 'RFL'
			And D.Field7 <> 'UNX'
			And D.Field20 = 'L'
			And Cast (Stuff (stuff(d.Field8,3,0,'/'),6,0,'/') As Date) = (Select Max (Cast (Stuff (stuff(d2.Field8,3,0,'/'),6,0,'/') As Date))
				From #TmpDataIOGenericFMLASTP D2
				Where D2.mapJobID = @intJobID
					And D2.mapRecordType = 'DT'
					And D2.mapDirectionFlag = 0
					And D2.KeyField1 = D.KeyField1
					And D2.Field6 = 'RFL'
					And D2.Field7 <> 'UNX'
					And D2.Field20 = 'L')

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
		
		/******************************************************************
		Write Detail Records - Leaves STP RFL
		*******************************************************************/
		Set @varLogMsg = 'Write Detail Records - Leaves STP RFL'

		Insert Into DataIOGenericFMLA (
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
			Field20,
			Field49)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DT',																													-- mapRecordType
			Null,																													-- mapActionCode
			Null,																													-- mapErrorCode
			D.KeyField1,																											-- KeyField1
			'RFL',																													-- KeyField2
			'STP',																													-- KeyField3
			D.Field1,																												-- Record Type',
			RTrim (D.Field2),																										-- Employee ID'
			RTrim (D.Field3),																										-- Employee Name',
			D.Field4,																												-- Social Security Number',
			D.Field5,																												-- Original Leave Start Date',
			'RFL',																													-- 'Action Code',
			'STP',																													-- 'Action Reason Code',
			D.Field8,																												-- 'Expected Return to Work Date',
			D.Field9,																													-- 'Actual Return to Work Date',
			'N',																													-- 'Correction Indicator',
			Case
				When IsNull (DPLA.Field31,0) = 0 Then 'Y'
				When Cast (Stuff (stuff(D.Field8,3,0,'/'),6,0,'/') As Date) > @dRunDate Then 'Y'
				When DPLA.Field11 = 'Y' Then 'Y'
				Else 'N'
			End,																													-- 'Cancellation Indicator',
			D.Field12,																												-- 'Action/Reason Effective Date',
			D.Field13,																												-- 'Case Number',
			D.Field14,																												-- 'Category Minor',
			D.Field15,																												-- 'Original Start Date',
			D.Field16,																												-- 'Work State'
			D.Field17,
			D.Field20,
			@varLogMsg
		From DataIOGenericFMLA D
		Inner Join DataIOGenericFMLA DPLA
			On	DPLA.mapJobId = D.mapJobId
			And DPLA.mapRecordType = 'DT'
			And DPLA.Keyfield1 = D.Keyfield1
			And DPLA.KeyField2 = 'PLA' 
			And DPLA.Keyfield3 = D.Keyfield3
		Where D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field6 = 'RFL'
			And D.Field7 <> 'UNX'
			And D.Field20 = 'L'
			And D.Field9 Is Not Null
			And Cast (Stuff (stuff(d.Field8,3,0,'/'),6,0,'/') As Date) = (Select Max (Cast (Stuff (stuff(d2.Field8,3,0,'/'),6,0,'/') As Date))
				From #TmpDataIOGenericFMLASTP D2
				Where D2.mapJobID = @intJobID
					And D2.mapRecordType = 'DT'
					And D2.mapDirectionFlag = 0
					And D2.KeyField1 = D.KeyField1
					And D2.Field6 = 'RFL'
					And D2.Field7 <> 'UNX'
					And D2.Field20 = 'L')

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
		/******************************************************************
		Write Detail Records - Claims
		*******************************************************************/
		Set @varLogMsg = 'Write Detail Records - Claims'

		Insert Into DataIOGenericFMLA (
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
			Field20,
			Field30,
			Field31,
			Field49)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DT',																													-- mapRecordType
			Null,																													-- mapActionCode
			Null,																													-- mapErrorCode
			C.ClaimId,																												-- KeyField1
			C.ClaimId,																												-- KeyField2
			C.ClaimId,																												-- KeyField3
			'D',																													-- Record Type',
			RTrim (IsNull (TCSDemo.EmployeeID,ICI.EmployeeID)),																		-- Employee ID',
			Rtrim (Rtrim (ME.NameLast) + ', ' + Rtrim (ME.NameFirst) + ' ' + Left (ME.NameMiddle,1)),								-- Employee Name',
			'000000000',																											-- Social Security Number',
			Replace (Convert(VarChar(10), IsNull (CLI.DisabilityBeginDate, DateAdd (dd,1,CLI.LastWorkDate)), 101),'/',''),			-- 'Original Leave Start Date',
			Case
				When IA.PolicyId = 910658 Then 'LOA'
				When IA.PolicyId = 953338 Then 'LOA'
				When IA.PolicyId = 910660 Then 'LOA'
				When IA.PolicyId = 630155 And IP.EligibilityGroupLabelCode = '100' Then 'LOA'
				When C.AdminAreaCode = 'LTD' Then 'LOA'
				When TL.AdviceToPayServiceBenefitPercent = 100.00 Then 'PLA'
				When TL.AdviceToPayServiceBenefitPercent = 80.00 Then 'PLA'
				Else 'PLA'
			End,																													-- 'Action Code',
			Case
				When IA.PolicyId = 910658 And IP.EligibilityGroupLabelCode = '005' Then 'LTA'
				When IA.PolicyId = 910658 Then 'LIS'
				When IA.PolicyId = 953338 Then 'LIS'
				When C.AdminAreaCode = 'LTD' Then 'LIS'
				When IA.PolicyId = 910660 Then 'UML'
				When IA.PolicyId = 630155 And IP.EligibilityGroupLabelCode = '100' Then 'UML'
				When TL.AdviceToPayServiceBenefitPercent = 100.00 Then 'S00'
				When TL.AdviceToPayServiceBenefitPercent = 80.00 Then 'S80'
				Else 'S00'
			End,																													-- 'Action Reason Code',
			Case
				When	IA.PolicyId = 910658
					or	IA.PolicyId = 953338
					or	C.AdminAreaCode = 'LTD' Then Replace (Convert(VarChar(10), DateAdd (mm,36,DateAdd (dd,1,CLI.LastWorkDate)), 101),'/','')
				Else Replace (Convert(VarChar(10), IsNull (DateAdd (dd,1,CT.DisabilityCertifyEndDate),DateAdd (dd,@AddDaysForERTWCalc,IsNull (CLI.DisabilityBeginDate, DateAdd (dd,1,CLI.LastWorkDate)))), 101),'/','')
			End,																													-- 'Expected Return to Work Date',
			Null,																													-- 'Actual Return to Work Date',
			'N',																													-- Correction Indicator',
			Case
				When CSM.TypeCode = 'Denial' Then 'Y' 
				When TL.AdviceToPayServiceBenefitPercent = 80.00 And Cast (Ev.ConfirmedRTWDate As Date) < Cast (TL.BeginDate As Date) Then 'Y'
				When CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode = 'MUERR' Then 'Y'
				When ClaimStatusEventCode = 'CL' And ClaimStatusTypeCode = 'DENIAL' And ClaimStatusReasonCode = '191' Then 'Y'
				When Not (		IA.PolicyId In (910658,953338,910660)
							or	C.AdminAreaCode = 'LTD'
							or	(IA.PolicyId = 630155 And IP.EligibilityGroupLabelCode = '100'))
					and CT.DisabilityCertifyEndDate < TL.BeginDate Then 'Y'
				When Not (		IA.PolicyId In (910658,953338,910660)
							or	C.AdminAreaCode = 'LTD'
							or	(IA.PolicyId = 630155 And IP.EligibilityGroupLabelCode = '100'))
					And TL.AdviceToPayServiceBenefitPercent = 80.00 
					And CT.DisabilityCertifyEndDate Is Null Then 'Y' 
				Else 'N'
			End,																													-- 'Cancellation Indicator',
			Case
				When IA.PolicyId = 910658 And IP.EligibilityGroupLabelCode = '005' Then Replace (Convert(VarChar(10), DateAdd(d, 1, IsNull (LCC.UserEliminationPeriodEndDate,LCC.PlanEliminationPeriodEndDate)), 101),'/','')
				When IA.PolicyId = 910658 Then Replace (Convert(VarChar(10), DateAdd(d, 1, IsNull (LCC.UserEliminationPeriodEndDate,LCC.PlanEliminationPeriodEndDate)), 101),'/','')
				When IA.PolicyId = 953338 Then Replace (Convert(VarChar(10), DateAdd(d, 1, IsNull (LCC.UserEliminationPeriodEndDate,LCC.PlanEliminationPeriodEndDate)), 101),'/','')
				When C.AdminAreaCode = 'LTD' Then Replace (Convert(VarChar(10), DateAdd(d, 1, IsNull (LCC.UserEliminationPeriodEndDate,LCC.PlanEliminationPeriodEndDate)), 101),'/','')
				When TL.ClaimId Is Not Null Then Replace (Convert(VarChar(10),TL.BeginDate, 101),'/','')
				When IA.PolicyId = 630155 And IP.EligibilityGroupLabelCode = '100' Then Replace (Convert(VarChar(10), IsNull (DateAdd (dd,14,CLI.DisabilityBeginDate), DateAdd (dd,15,CLI.LastWorkDate)), 101),'/','')
				Else Replace (Convert(VarChar(10), IsNull (DateAdd (dd,7,CLI.DisabilityBeginDate), DateAdd (dd,8,CLI.LastWorkDate)), 101),'/','')
			End,																													-- 'Action/Reason Effective Date',
			IsNull (Ev.EventID,C.ClaimId),																							-- 'Case Number',
			Null,																													-- 'Category Minor',
			Null,																													-- 'Original Start Date',
			Case
				When C.AdminAreaCode In ('STD','SIS') And TCSDemo.WorkStateProvince In ('CA', 'NJ', 'HI', 'RI') Then TCSDemo.WorkStateProvince 
			End,																													-- ' Work State'
			Replace (ME.SSN,'-',''),
			'C',
			Case
				When CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode = 'MUERR' Then 'MUERR' 
				When ClaimStatusEventCode = 'CL' And ClaimStatusTypeCode = 'DENIAL' And ClaimStatusReasonCode = '191' Then 'MUERR'
				When TL.AdviceToPayServiceBenefitPercent = 80.00 And Cast (Ev.ConfirmedRTWDate As Date) < Cast (TL.BeginDate As Date) Then 'MUERR'
				When Not (		IA.PolicyId In (910658,953338,910660)
							or	C.AdminAreaCode = 'LTD'
							or	(IA.PolicyId = 630155 And IP.EligibilityGroupLabelCode = '100'))
					and CT.DisabilityCertifyEndDate < TL.BeginDate Then 'MUERR' 
				When Not (		IA.PolicyId In (910658,953338,910660)
							or	C.AdminAreaCode = 'LTD'
							or	(IA.PolicyId = 630155 And IP.EligibilityGroupLabelCode = '100'))
					And TL.AdviceToPayServiceBenefitPercent = 80.00 
					And CT.DisabilityCertifyEndDate Is Null Then 'MUERR' 
			End,
			Case
				When	IA.PolicyId = 910658
					or	IA.PolicyId = 953338
					or	C.AdminAreaCode = 'LTD' Then Null
				When CT.DisabilityCertifyEndDate Is Null Then 1
			End,																													-- Calculated Expected RTW
			@varLogMsg
		From DataIOClaim C
		Inner Join DataIOClaimantInfo CLI
			On	CLI.SubscriberID = C.SubscriberID
			And CLI.ClaimID = C.ClaimID
			And CLI.mapJobID = C.mapJobID
		Left Join #TmpCertThrough CT
			On CT.ClaimId = C.ClaimId
		Inner Join DataIOMember ME
			On	C.SubscriberID = ME.SubscriberID
			And C.mapJobID = ME.mapJobID
		Left Join DataIOTCSDemo TCSDemo
			On	TCSDemo.mapJobID = ME.mapJobId
			And	TCSDemo.EmployeeTaxpayerID = Replace (ME.SSN,'-','')
		Left Outer Join DataIOClaimStatus CS
			On	CS.ClaimId = C.ClaimId
			And	CS.mapJobId = C.mapJobID
			And Cast (CS.BeginRowDate As Date)<= @dRunDate
			And Cast (CS.EndRowDate As Date)>= @dRunDate
			And CS.BeginRowDate = (Select Max (CS2.BeginRowDate)
								From DataIOClaimStatus CS2
								Where	CS2.ClaimId = C.ClaimId
									And	CS2.mapJobId = C.mapJobID
									And Cast (CS2.BeginRowDate As Date)<= @dRunDate
									And Cast (CS2.EndRowDate As Date)>= @dRunDate)
		Inner Join #TmpRTWDates Ev
			On Ev.ClaimId = C.ClaimId
		Left Join DataIOInsuredClaimInfo ICI
			On	ICI.mapJobID = C.mapJobID
			And ICI.ClaimID = C.ClaimID
		Inner Join DataIOIndividualAgreement IA
			On	IA.mapJobId = C.mapJobId
			And IA.ClaimId = C.ClaimId
		Left Join DataIOFMLLEave Lv
			On	Lv.mapJobId = C.mapJobId
			And	Lv.EventID = Ev.EventId
		Left Outer Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = C.mapJobId
			And CL.ClassificationID = Lv.ClassificationID
		Left Join #TierList TL
			On TL.ClaimId = C.ClaimId
		Left Join DataIOIndividualPlan IP
			On IP.mapJobID = C.mapJobID
			And IP.ClaimID = C.ClaimID
		Inner Join carOCIClaimStatusMapping CSM
			On		CSM.Typecode = CS.ClaimStatusTypeCode
			And ReasonCode = CS.ClaimStatusReasonCode
		Left Join DataIOLTDClaimCoverage LCC
			On	LCC.mapJobId = C.mapJobId
			And LCC.ClaimId = C.ClaimId
		Where C.mapJobId = @intJobID
		
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Write Detail Records - Claims PTO
		*************************************************************************/	
		Set @varLogMsg = 'Write Detail Records - Claims PTO'

		Insert Into DataIOGenericFMLA (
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
			Field20,
			Field30,
			Field31,
			Field49)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DT',																													-- mapRecordType
			Null,																													-- mapActionCode
			Null,																													-- mapErrorCode
			C.ClaimId,																												-- KeyField1
			C.ClaimId,																												-- KeyField2
			C.ClaimId,																												-- KeyField3
			'D',																													-- Record Type',
			RTrim (IsNull (TCSDemo.EmployeeID,ICI.EmployeeID)),																		-- Employee ID',
			Rtrim (Rtrim (ME.NameLast) + ', ' + Rtrim (ME.NameFirst) + ' ' + Left (ME.NameMiddle,1)),								-- Employee Name',
			'000000000',																											-- Social Security Number',
			Replace (Convert(VarChar(10), IsNull (CLI.DisabilityBeginDate, DateAdd (dd,1,CLI.LastWorkDate)), 101),'/',''),			-- 'Original Leave Start Date',
			'PLA',																													-- 'Action Code',
			'PTO',																													-- 'Action Reason Code',
			Case
				When	IA.PolicyId = 910658
					or	IA.PolicyId = 953338
					or	C.AdminAreaCode = 'LTD' Then Replace (Convert(VarChar(10), DateAdd (mm,36,DateAdd (dd,1,CLI.LastWorkDate)), 101),'/','')
				Else Replace (Convert(VarChar(10), IsNull (DateAdd (dd,1,CT.DisabilityCertifyEndDate),DateAdd (dd,@AddDaysForERTWCalc,IsNull (CLI.DisabilityBeginDate, DateAdd (dd,1,CLI.LastWorkDate)))), 101),'/','')
			End,																													-- 'Expected Return to Work Date',
			Null,																													-- 'Actual Return to Work Date',
			'N',																													-- 'Correction Indicator',
			Case
				When CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode = 'MUERR' Then 'Y'
				When ClaimStatusEventCode = 'CL' And ClaimStatusTypeCode = 'DENIAL' And ClaimStatusReasonCode = '191' Then 'Y'
				Else 'N'
			End,																													-- 'Cancellation Indicator',
			Replace (Convert(VarChar(10), IsNull (CLI.DisabilityBeginDate, DateAdd (dd,1,CLI.LastWorkDate)), 101),'/',''),			-- 'Action/Reason Effective Date',
			IsNull (Ev.EventID,C.ClaimId),																							-- 'Case Number',
			Null,																													-- 'Category Minor',
			Null,																													-- 'Original Start Date',
			Case
				When C.AdminAreaCode In ('STD','SIS') And TCSDemo.WorkStateProvince In ('CA', 'NJ', 'HI', 'RI') Then TCSDemo.WorkStateProvince 
			End,																													-- ' Work State'
			Replace (ME.SSN,'-',''),
			'C',
			Case
				When CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode = 'MUERR' Then 'MUERR'
				When ClaimStatusEventCode = 'CL' And ClaimStatusTypeCode = 'DENIAL' And ClaimStatusReasonCode = '191' Then 'MUERR'
			End,
			Case
				When	IA.PolicyId = 910658
					or	IA.PolicyId = 953338
					or	C.AdminAreaCode = 'LTD' Then Null
				When CT.DisabilityCertifyEndDate Is Null Then 1
			End,																													-- Calculated Expected RTW
			@varLogMsg
		From DataIOClaim C
		Inner Join DataIOClaimantInfo CLI
			On	CLI.SubscriberID = C.SubscriberID
			And CLI.ClaimID = C.ClaimID
			And CLI.mapJobID = C.mapJobID
		Inner Join DataIOMember ME
			On	C.SubscriberID = ME.SubscriberID
			And C.mapJobID = ME.mapJobID
		Left Join DataIOTCSDemo TCSDemo
			On	TCSDemo.mapJobID = ME.mapJobId
			And	TCSDemo.EmployeeTaxpayerID = Replace (ME.SSN,'-','')
		Left Join #TmpCertThrough CT
			On CT.ClaimId = C.ClaimId
		Left Outer Join DataIOClaimStatus CS
			On	CS.ClaimId = C.ClaimId
			And	CS.mapJobId = C.mapJobID
			And Cast (CS.BeginRowDate As Date)<= @dRunDate
			And Cast (CS.EndRowDate As Date)>= @dRunDate
			And CS.BeginRowDate = (Select Max (CS2.BeginRowDate)
								From DataIOClaimStatus CS2
								Where	CS2.ClaimId = C.ClaimId
									And	CS2.mapJobId = C.mapJobID
									And Cast (CS2.BeginRowDate As Date)<= @dRunDate
									And Cast (CS2.EndRowDate As Date)>= @dRunDate)
		Left Join DataIOInsuredClaimInfo ICI
			On	ICI.mapJobID = C.mapJobID
			And ICI.ClaimID = C.ClaimID
		Inner Join DataIOIndividualAgreement IA
			On	IA.mapJobId = C.mapJobId
			And IA.ClaimId = C.ClaimId
		Inner Join #TmpRTWDates Ev
			On Ev.ClaimId = C.ClaimId
		Left Join DataIOFMLLEave Lv
			On	Lv.mapJobId = C.mapJobId
			And	Lv.EventID = Ev.EventId
		Left Outer Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = C.mapJobId
			And CL.ClassificationID = Lv.ClassificationID
		Left Join DataIOIndividualPlan IP
			On IP.mapJobID = C.mapJobID
			And IP.ClaimID = C.ClaimID
		Inner Join carOCIClaimStatusMapping CSM
			On		CSM.Typecode = CS.ClaimStatusTypeCode
			And ReasonCode = CS.ClaimStatusReasonCode
		Where C.mapJobId = @intJobID
			And C.AdminAreaCode <> 'LTD'
			And IA.PolicyId Not In (910658,953338)

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Write Detail Records - Claims RFL PTO
		*************************************************************************/	
		Set @varLogMsg = 'Write Detail Records - Claims RFL PTO'

		Insert Into DataIOGenericFMLA (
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
			Field20,
			Field30,
			Field31,
			Field60,
			Field49)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DT',																													-- mapRecordType
			Null,																													-- mapActionCode
			Null,																													-- mapErrorCode
			C.ClaimId,																												-- KeyField1
			C.ClaimId,																												-- KeyField2
			C.ClaimId,																												-- KeyField3
			'D',																													-- Record Type',
			RTrim (IsNull (TCSDemo.EmployeeID,ICI.EmployeeID)),																		-- Employee ID',
			Rtrim (Rtrim (ME.NameLast) + ', ' + Rtrim (ME.NameFirst) + ' ' + Left (ME.NameMiddle,1)),								-- Employee Name',
			'000000000',																											-- Social Security Number',
			Replace (Convert(VarChar(10), IsNull (CLI.DisabilityBeginDate, DateAdd (dd,1,CLI.LastWorkDate)), 101),'/',''),			-- 'Original Leave Start Date',
			'RFL',																													-- 'Action Code',
			'PTO',																													-- 'Action Reason Code',
			Case
				When IA.PolicyId = 910658 or IA.PolicyId = 953338 or C.AdminAreaCode = 'LTD' Then Replace (Convert(VarChar(10), DateAdd (mm,36,DateAdd (dd,1,CLI.LastWorkDate)), 101),'/','')
				Else Replace (Convert(VarChar(10), IsNull (DateAdd (dd,1,CT.DisabilityCertifyEndDate),DateAdd (dd,@AddDaysForERTWCalc,IsNull (CLI.DisabilityBeginDate, DateAdd (dd,1,CLI.LastWorkDate)))), 101),'/','')
			End,																													-- 'Expected Return to Work Date',
			Case
				When (CSM.TypeCode = 'Denial'  or (CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode = 'MUERR')) 
					And Ev.ConfirmedRTWDate Is Not Null
					And Ev.ConfirmedRTWDate >	Case
													When IA.PolicyId = 910658 And IP.EligibilityGroupLabelCode = '005' Then IsNull (DateAdd (dd,14,CLI.DisabilityBeginDate), DateAdd (dd,15,CLI.LastWorkDate))
													When IA.PolicyId = 630155 And IP.EligibilityGroupLabelCode = '100' Then IsNull (DateAdd (dd,14,CLI.DisabilityBeginDate), DateAdd (dd,15,CLI.LastWorkDate))
													Else IsNull (DateAdd (dd,7,CLI.DisabilityBeginDate), DateAdd (dd,8,CLI.LastWorkDate))
												End Then Null																													
				When Ev.ConfirmedRTWDate Is Not Null Then Replace (Convert(VarChar(10), Ev.ConfirmedRTWDate, 101),'/','')
			End,																													-- 'Actual Return to Work Date',
			'N',																													-- Correction Indicator',
			Case
				When CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode = 'MUERR' Then 'Y'
				When ClaimStatusEventCode = 'CL' And ClaimStatusTypeCode = 'DENIAL' And ClaimStatusReasonCode = '191' Then 'Y'
				Else 'N'
			End,																													-- 'Cancellation Indicator',
			Case
				When (CSM.TypeCode = 'Denial'  or (CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode = 'MUERR'))
					 And Ev.ConfirmedRTWDate  Is Not Null 
					And Cast (Ev.ConfirmedRTWDate As DateTime) <=	Case
																		When IA.PolicyId = 910658 And IP.EligibilityGroupLabelCode = '005' Then IsNull (DateAdd (dd,14,CLI.DisabilityBeginDate), DateAdd (dd,15,CLI.LastWorkDate))
																		When IA.PolicyId = 630155 And IP.EligibilityGroupLabelCode = '100' Then IsNull (DateAdd (dd,14,CLI.DisabilityBeginDate), DateAdd (dd,15,CLI.LastWorkDate))
																		Else IsNull (DateAdd (dd,7,CLI.DisabilityBeginDate), DateAdd (dd,8,CLI.LastWorkDate))
																	End Then Replace (Convert(VarChar(10), Ev.ConfirmedRTWDate, 101),'/','')
				When IA.PolicyId = 910658 And IP.EligibilityGroupLabelCode = '005' Then Replace (Convert(VarChar(10), IsNull (DateAdd (dd,14,CLI.DisabilityBeginDate), DateAdd (dd,15,CLI.LastWorkDate)), 101),'/','')
				When IA.PolicyId = 630155 And IP.EligibilityGroupLabelCode = '100' Then Replace (Convert(VarChar(10), IsNull (DateAdd (dd,14,CLI.DisabilityBeginDate), DateAdd (dd,15,CLI.LastWorkDate)), 101),'/','')
				Else Replace (Convert(VarChar(10), IsNull (DateAdd (dd,7,CLI.DisabilityBeginDate), DateAdd (dd,8,CLI.LastWorkDate)), 101),'/','')
			End,																													-- 'Action/Reason Effective Date',
			IsNull (Ev.EventID,C.ClaimId),																							-- 'Case Number',
			Null,																													-- 'Category Minor',
			Null,																													-- 'Original Start Date',
			Case
				When C.AdminAreaCode In ('STD','SIS') And TCSDemo.WorkStateProvince In ('CA', 'NJ', 'HI', 'RI') Then TCSDemo.WorkStateProvince 
			End,																													-- ' Work State'
			Replace (ME.SSN,'-',''),
			'C',
			Case
				When CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode = 'MUERR' Then 'MUERR'
				When ClaimStatusEventCode = 'CL' And ClaimStatusTypeCode = 'DENIAL' And ClaimStatusReasonCode = '191' Then 'MUERR'
			End,
			Case
				When	IA.PolicyId = 910658
					or	IA.PolicyId = 953338
					or	C.AdminAreaCode = 'LTD' Then Null
				When CT.DisabilityCertifyEndDate Is Null Then 1
			End,																													-- Calculated Expected RTW
			Case
				When IA.PolicyId = 910658 And IP.EligibilityGroupLabelCode = '005' Then Replace (Convert(VarChar(10), IsNull (DateAdd (dd,14,CLI.DisabilityBeginDate), DateAdd (dd,15,CLI.LastWorkDate)), 101),'/','')
				When IA.PolicyId = 630155 And IP.EligibilityGroupLabelCode = '100' Then Replace (Convert(VarChar(10), IsNull (DateAdd (dd,14,CLI.DisabilityBeginDate), DateAdd (dd,15,CLI.LastWorkDate)), 101),'/','')
				Else Replace (Convert(VarChar(10), IsNull (DateAdd (dd,7,CLI.DisabilityBeginDate), DateAdd (dd,8,CLI.LastWorkDate)), 101),'/','')
			End,																													-- 'Action/Reason Effective Date',
			@varLogMsg
		From DataIOClaim C
		Inner Join DataIOClaimantInfo CLI
			On	CLI.SubscriberID = C.SubscriberID
			And CLI.ClaimID = C.ClaimID
			And CLI.mapJobID = C.mapJobID
		Inner Join DataIOMember ME
			On	C.SubscriberID = ME.SubscriberID
			And C.mapJobID = ME.mapJobID
		Left Join DataIOTCSDemo TCSDemo
			On	TCSDemo.mapJobID = ME.mapJobId
			And	TCSDemo.EmployeeTaxpayerID = Replace (ME.SSN,'-','')
		Left Join #TmpCertThrough CT
			On CT.ClaimId = C.ClaimId
		Left Outer Join DataIOClaimStatus CS
			On	CS.ClaimId = C.ClaimId
			And	CS.mapJobId = C.mapJobID
			And Cast (CS.BeginRowDate As Date)<= @dRunDate
			And Cast (CS.EndRowDate As Date)>= @dRunDate
			And CS.BeginRowDate = (Select Max (CS2.BeginRowDate)
								From DataIOClaimStatus CS2
								Where	CS2.ClaimId = C.ClaimId
									And	CS2.mapJobId = C.mapJobID
									And Cast (CS2.BeginRowDate As Date)<= @dRunDate
									And Cast (CS2.EndRowDate As Date)>= @dRunDate)
		Left Join DataIOInsuredClaimInfo ICI
			On	ICI.mapJobID = C.mapJobID
			And ICI.ClaimID = C.ClaimID
		Inner Join DataIOIndividualAgreement IA
			On	IA.mapJobId = C.mapJobId
			And IA.ClaimId = C.ClaimId
		Inner Join #TmpRTWDates Ev
			On Ev.ClaimId = C.ClaimId
		Left Join DataIOFMLLEave Lv
			On	Lv.mapJobId = C.mapJobId
			And	Lv.EventID = Ev.EventId
		Left Outer Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = C.mapJobId
			And CL.ClassificationID = Lv.ClassificationID
		Left Join DataIOIndividualPlan IP
			On IP.mapJobID = C.mapJobID
			And IP.ClaimID = C.ClaimID
		Inner Join carOCIClaimStatusMapping CSM
			On		CSM.Typecode = CS.ClaimStatusTypeCode
			And ReasonCode = CS.ClaimStatusReasonCode
		Where C.mapJobId = @intJobID
			And C.AdminAreaCode <> 'LTD'
			And IA.PolicyId Not In (910658,953338)

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Write Detail Records - Claims RFL
		*************************************************************************/	
		Set @varLogMsg = 'Write Detail Records - Claims RFL'

		Select *
		Into #DataIOGenericFMLADMAT
		From DataIOGenericFMLA
		Where	mapJobId = @intJobID
			And mapRecordType = 'DT'

		Insert Into DataIOGenericFMLA (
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
			Field20,
			Field30,
			Field31,
			Field59,
			Field60,
			Field49)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DT',																													-- mapRecordType
			Null,																													-- mapActionCode
			Null,																													-- mapErrorCode
			C.ClaimId,																												-- KeyField1
			'RFL',																													-- KeyField2
			C.ClaimId,																												-- KeyField3
			'D',																													-- Record Type',
			RTrim (IsNull (TCSDemo.EmployeeID,ICI.EmployeeID)),																		-- Employee ID',
			Rtrim (Rtrim (ME.NameLast) + ', ' + Rtrim (ME.NameFirst) + ' ' + Left (ME.NameMiddle,1)),								-- Employee Name',
			'000000000',																											-- Social Security Number',
			Replace (Convert(VarChar(10), IsNull (CLI.DisabilityBeginDate, DateAdd (dd,1,CLI.LastWorkDate)), 101),'/',''),			-- 'Original Leave Start Date',
			'RFL',																													-- 'Action Code',
			Case
				When IA.PolicyId = 910658 And IP.EligibilityGroupLabelCode = '005' Then 'LTA'
				When IA.PolicyId = 910658 Then 'LIS'
				When IA.PolicyId = 953338 Then 'LIS'
				When C.AdminAreaCode = 'LTD' Then 'LIS'
				When IA.PolicyId = 910660 Then 'UML'
				When IA.PolicyId = 910658 And IP.EligibilityGroupLabelCode = '005' Then 'STD'
				When IA.PolicyId = 630155 And IP.EligibilityGroupLabelCode = '100' Then 'UML'
				When TL.AdviceToPayServiceBenefitPercent = 100.00 Then 'S00'
				When TL.AdviceToPayServiceBenefitPercent = 80.00 Then 'S80'
				Else 'S00'
			End,																													-- 'Action Reason Code',
			Case
				When (IA.PolicyId = 910658 And IP.EligibilityGroupLabelCode = '005') or IA.PolicyId = 910658 or IA.PolicyId = 953338 or C.AdminAreaCode = 'LTD' Then Replace (Convert(VarChar(10), DateAdd (mm,36,DateAdd (dd,1,CLI.LastWorkDate)), 101),'/','')
				Else Replace (Convert(VarChar(10), IsNull (DateAdd (dd,1,CT.DisabilityCertifyEndDate),DateAdd (dd,@AddDaysForERTWCalc,IsNull (CLI.DisabilityBeginDate, DateAdd (dd,1,CLI.LastWorkDate)))), 101),'/','')
			End,																													-- 'Expected Return to Work Date',
			Case 
--				When NPPAll.ClaimId Is Not Null And TLS.ActualReturnToWorkDate Is Not Null Then TLS.ActualReturnToWorkDate
				When DMAT.Keyfield1 Is Not Null Then Null
				When TL.AdviceToPayServiceBenefitPercent = 100.00 And TL80.ClaimId Is Not Null Then Null
				When TL.AdviceToPayServiceBenefitPercent = 80.00 And Ev.ConfirmedRTWDate < Cast (TL.BeginDate As Date) Then Null
				When Ev.ConfirmedRTWDate Is Not Null Then Replace (Convert(VarChar(10), Ev.ConfirmedRTWDate, 101),'/','')
				When (C.AdminAreaCode = 'LTD' or IA.PolicyId In (910658,953338)) And CSM.Description like '%RTW%' Then Replace (Convert(VarChar(10), Cast (CS.ClaimStatusEffectiveDate As Date), 101),'/','')
			End,																													-- 'Actual Return to Work Date',
			'N',																													-- Correction Indicator',
			Case
				When CSM.TypeCode = 'Denial' Then 'Y' 
				When TL.AdviceToPayServiceBenefitPercent = 80.00 And Ev.ConfirmedRTWDate < Cast (TL.BeginDate As Date) Then 'Y'
				When CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode = 'MUERR' Then 'Y'
				When ClaimStatusEventCode = 'CL' And ClaimStatusTypeCode = 'DENIAL' And ClaimStatusReasonCode = '191' Then 'Y'
				When Not (		IA.PolicyId In (910658,953338,910660)
							or	C.AdminAreaCode = 'LTD'
							or	(IA.PolicyId = 630155 And IP.EligibilityGroupLabelCode = '100'))
					and CT.DisabilityCertifyEndDate < TL.BeginDate Then 'Y'
				When Not (		IA.PolicyId In (910658,953338,910660)
							or	C.AdminAreaCode = 'LTD'
							or	(IA.PolicyId = 630155 And IP.EligibilityGroupLabelCode = '100'))
					And TL.AdviceToPayServiceBenefitPercent = 80.00 
					And CT.DisabilityCertifyEndDate Is Null Then 'Y' 
				Else 'N'
			End,																													-- 'Cancellation Indicator',
			Case
				When NPP.ClaimId Is Not Null Then Replace (Convert(VarChar(10), NPP.NPPBeginDate, 101),'/','')
				When DMAT.Keyfield1 Is Null And Ev.ConfirmedRTWDate Is Not Null And Not (TL.AdviceToPayServiceBenefitPercent = 100.00 And TL80.ClaimId Is Not Null) Then Replace (Convert(VarChar(10), Ev.ConfirmedRTWDate, 101),'/','')
				When (C.AdminAreaCode = 'LTD' or IA.PolicyId In (910658,953338)) And CSM.Description like '%RTW%' Then Replace (Convert(VarChar(10), Cast (CS.ClaimStatusEffectiveDate As Date), 101),'/','')
				When (C.AdminAreaCode = 'LTD' or IA.PolicyId In (910658,953338)) And CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode = 'TERM' Then Replace (Convert(VarChar(10), Cast (CS.ClaimStatusEffectiveDate As Date), 101),'/','')
				When IA.PolicyId = 910658 or IA.PolicyId = 953338 or C.AdminAreaCode = 'LTD' Then Replace (Convert(VarChar(10), DateAdd (mm,36,DateAdd (dd,1,CLI.LastWorkDate)), 101),'/','')
				When TL.ClaimId Is Not Null And DateAdd (dd,1,TL.EndDate) <= Cast (CT.DisabilityCertifyEndDate As Date) Then Replace (Convert(VarChar(10),DateAdd (dd,1,TL.EndDate), 101),'/','')
				When TL.ClaimId Is Not Null And DateAdd (dd,1,TL.EndDate) > Cast (CT.DisabilityCertifyEndDate As Date) Then Replace (Convert(VarChar(10),DateAdd (dd,1,CT.DisabilityCertifyEndDate), 101),'/','')
				When IA.PolicyId = 910658 And IP.EligibilityGroupLabelCode = '005' Then Replace (Convert(VarChar(10), DateAdd (dd,1,CT.DisabilityCertifyEndDate), 101),'/','')
				When IA.PolicyId = 630155 And IP.EligibilityGroupLabelCode = '100' Then Replace (Convert(VarChar(10), DateAdd (dd,1,CT.DisabilityCertifyEndDate), 101),'/','')
				When TL.ClaimId Is Not Null And TL.AdviceToPayServiceBenefitPercent = 100.00 Then Replace (Convert(VarChar(10), IsNull (DateAdd (dd,1,CT.DisabilityCertifyEndDate),DateAdd (dd,@AddDaysForERTWCalc,IsNull (CLI.DisabilityBeginDate, DateAdd (dd,1,CLI.LastWorkDate)))), 101),'/','')
				When CT.DisabilityCertifyEndDate Is Null Then Replace (Convert(VarChar(10), IsNull (DateAdd (dd,1,CT.DisabilityCertifyEndDate),DateAdd (dd,@AddDaysForERTWCalc,IsNull (CLI.DisabilityBeginDate, DateAdd (dd,1,CLI.LastWorkDate)))), 101),'/','')
				Else Replace (Convert(VarChar(10), IsNull (DateAdd (dd,7,CLI.DisabilityBeginDate), DateAdd (dd,8,CLI.LastWorkDate)), 101),'/','')
			End,																													-- 'Action/Reason Effective Date',
			IsNull (Ev.EventID,C.ClaimId),																							-- 'Case Number',
			Null,																													-- 'Category Minor',
			Null,																													-- 'Original Start Date',
			Case
				When C.AdminAreaCode In ('STD','SIS') And TCSDemo.WorkStateProvince In ('CA', 'NJ', 'HI', 'RI') Then TCSDemo.WorkStateProvince 
			End,																													-- ' Work State'
			Replace (ME.SSN,'-',''),
			'C',
			Case
				When CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode = 'MUERR' Then 'MUERR' 
				When ClaimStatusEventCode = 'CL' And ClaimStatusTypeCode = 'DENIAL' And ClaimStatusReasonCode = '191' Then 'MUERR'
				When TL.AdviceToPayServiceBenefitPercent = 80.00 And Ev.ConfirmedRTWDate < Cast (TL.BeginDate As Date) Then 'MUERR'
				When Not (		IA.PolicyId In (910658,953338,910660)
							or	C.AdminAreaCode = 'LTD'
							or	(IA.PolicyId = 630155 And IP.EligibilityGroupLabelCode = '100'))
					and CT.DisabilityCertifyEndDate < TL.BeginDate Then 'MUERR'
			End,
			Case
				When	IA.PolicyId = 910658
					or	IA.PolicyId = 953338
					or	C.AdminAreaCode = 'LTD' Then Null
				When CT.DisabilityCertifyEndDate Is Null Then 1
			End,																													-- Calculated Expected RTW
			Case
				When NPP.ClaimId Is Not Null Then Replace (Convert(VarChar(10), NPP.NPPBeginDate, 101),'/','')
				When IA.PolicyId = 910658 or IA.PolicyId = 953338 or C.AdminAreaCode = 'LTD' Then Replace (Convert(VarChar(10), DateAdd (mm,36,DateAdd (dd,1,CLI.LastWorkDate)), 101),'/','')
				When TL.ClaimId Is Not Null And DateAdd (dd,1,TL.EndDate) <= Cast (CT.DisabilityCertifyEndDate As Date) Then Replace (Convert(VarChar(10),DateAdd (dd,1,TL.EndDate), 101),'/','')
				When TL.ClaimId Is Not Null And DateAdd (dd,1,TL.EndDate) > Cast (CT.DisabilityCertifyEndDate As Date) Then Replace (Convert(VarChar(10),DateAdd (dd,1,CT.DisabilityCertifyEndDate), 101),'/','')
				When IA.PolicyId = 910658 And IP.EligibilityGroupLabelCode = '005' Then Replace (Convert(VarChar(10), DateAdd (dd,1,CT.DisabilityCertifyEndDate), 101),'/','')
				When IA.PolicyId = 630155 And IP.EligibilityGroupLabelCode = '100' Then Replace (Convert(VarChar(10), DateAdd (dd,1,CT.DisabilityCertifyEndDate), 101),'/','')
				When TL.ClaimId Is Not Null And TL.AdviceToPayServiceBenefitPercent = 100.00 Then Replace (Convert(VarChar(10), IsNull (DateAdd (dd,1,CT.DisabilityCertifyEndDate),DateAdd (dd,@AddDaysForERTWCalc,IsNull (CLI.DisabilityBeginDate, DateAdd (dd,1,CLI.LastWorkDate)))), 101),'/','')
				When CT.DisabilityCertifyEndDate Is Null Then Replace (Convert(VarChar(10), IsNull (DateAdd (dd,1,CT.DisabilityCertifyEndDate),DateAdd (dd,@AddDaysForERTWCalc,IsNull (CLI.DisabilityBeginDate, DateAdd (dd,1,CLI.LastWorkDate)))), 101),'/','')
				Else Replace (Convert(VarChar(10), IsNull (DateAdd (dd,7,CLI.DisabilityBeginDate), DateAdd (dd,8,CLI.LastWorkDate)), 101),'/','')
			End,																													-- 'Action/Reason Effective Date',
			Case
--				When NPPAll.ClaimId Is Not Null And TLS.ActualReturnToWorkDate Is Not Null Then TLS.ActionReasonEffectiveDate
				When NPP.ClaimId Is Not Null Then Replace (Convert(VarChar(10), NPP.NPPBeginDate, 101),'/','')
				When IA.PolicyId = 910658 or IA.PolicyId = 953338 or C.AdminAreaCode = 'LTD' Then Replace (Convert(VarChar(10), DateAdd (mm,36,DateAdd (dd,1,CLI.LastWorkDate)), 101),'/','')
				When TL.ClaimId Is Not Null And DateAdd (dd,1,TL.EndDate) <= Cast (CT.DisabilityCertifyEndDate As Date) Then Replace (Convert(VarChar(10),DateAdd (dd,1,TL.EndDate), 101),'/','')
				When TL.ClaimId Is Not Null And DateAdd (dd,1,TL.EndDate) > Cast (CT.DisabilityCertifyEndDate As Date) Then Replace (Convert(VarChar(10),DateAdd (dd,1,CT.DisabilityCertifyEndDate), 101),'/','')
				When IA.PolicyId = 910658 And IP.EligibilityGroupLabelCode = '005' Then Replace (Convert(VarChar(10), DateAdd (dd,1,CT.DisabilityCertifyEndDate), 101),'/','')
				When IA.PolicyId = 630155 And IP.EligibilityGroupLabelCode = '100' Then Replace (Convert(VarChar(10), DateAdd (dd,1,CT.DisabilityCertifyEndDate), 101),'/','')
				When TL.ClaimId Is Not Null And TL.AdviceToPayServiceBenefitPercent = 100.00 Then Replace (Convert(VarChar(10), IsNull (DateAdd (dd,1,CT.DisabilityCertifyEndDate),DateAdd (dd,@AddDaysForERTWCalc,IsNull (CLI.DisabilityBeginDate, DateAdd (dd,1,CLI.LastWorkDate)))), 101),'/','')
				When CT.DisabilityCertifyEndDate Is Null Then Replace (Convert(VarChar(10), IsNull (DateAdd (dd,1,CT.DisabilityCertifyEndDate),DateAdd (dd,@AddDaysForERTWCalc,IsNull (CLI.DisabilityBeginDate, DateAdd (dd,1,CLI.LastWorkDate)))), 101),'/','')
				Else Replace (Convert(VarChar(10), IsNull (DateAdd (dd,7,CLI.DisabilityBeginDate), DateAdd (dd,8,CLI.LastWorkDate)), 101),'/','')
			End,																													-- 'Action/Reason Effective Date',
			@varLogMsg
		From DataIOClaim C
		Inner Join DataIOClaimantInfo CLI
			On	CLI.SubscriberID = C.SubscriberID
			And CLI.ClaimID = C.ClaimID
			And CLI.mapJobID = C.mapJobID
		Left Join #TmpCertThrough CT
			On CT.ClaimId = C.ClaimId
		Inner Join DataIOMember ME
			On	C.SubscriberID = ME.SubscriberID
			And C.mapJobID = ME.mapJobID
		Left Join DataIOTCSDemo TCSDemo
			On	TCSDemo.mapJobID = ME.mapJobId
			And	TCSDemo.EmployeeTaxpayerID = Replace (ME.SSN,'-','')
		Left Outer Join DataIOClaimStatus CS
			On	CS.ClaimId = C.ClaimId
			And	CS.mapJobId = C.mapJobID
			And Cast (CS.BeginRowDate As Date)<= @dRunDate
			And Cast (CS.EndRowDate As Date)>= @dRunDate
			And CS.BeginRowDate = (Select Max (CS2.BeginRowDate)
								From DataIOClaimStatus CS2
								Where	CS2.ClaimId = C.ClaimId
									And	CS2.mapJobId = C.mapJobID
									And Cast (CS2.BeginRowDate As Date)<= @dRunDate
									And Cast (CS2.EndRowDate As Date)>= @dRunDate)
		Left Join DataIOInsuredClaimInfo ICI
			On	ICI.mapJobID = C.mapJobID
			And ICI.ClaimID = C.ClaimID
		Inner Join DataIOIndividualAgreement IA
			On	IA.mapJobId = C.mapJobId
			And IA.ClaimId = C.ClaimId
		Inner Join #TmpRTWDates Ev
			On Ev.ClaimId = C.ClaimId
		Left Join DataIOFMLLEave Lv
			On	Lv.mapJobId = C.mapJobId
			And	Lv.EventID = Ev.EventId
		Left Outer Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = C.mapJobId
			And CL.ClassificationID = Lv.ClassificationID
		Left Join #TierList TL
			On TL.ClaimId = C.ClaimId
		Left Join #TierList TL80
			On TL80.ClaimId = C.ClaimId
			And CT.DisabilityCertifyEndDate >= TL80.BeginDate
			And TL80.AdviceToPayServiceBenefitPercent = 80.00 
			And Not (Ev.ConfirmedRTWDate Is Not Null And Ev.ConfirmedRTWDate < Cast (TL80.BeginDate As Date))
		Left Join DataIOIndividualPlan IP
			On IP.mapJobID = C.mapJobID
			And IP.ClaimID = C.ClaimID
		Inner Join carOCIClaimStatusMapping CSM
			On		CSM.Typecode = CS.ClaimStatusTypeCode
			And ReasonCode = CS.ClaimStatusReasonCode
		Left Join #TmpNpp NPP
			On NPP.ClaimId = C.ClaimId
		Left Join #DataIOGenericFMLADMAT DMAT
			On	DMAT.mapJobId = @intJobID
			And DMAT.mapRecordType = 'DT'
			And DMAT.Field13 = Ev.EventID
			And DMAT.KeyField1 <> C.ClaimId
			And DMAT.Field6 In ('LOA','PLA')
			And DMAT.Field7 = ('MAT')
			And DMAT.Field11 <> 'Y'
		Left join #TmpLastSentRecords TLS
			On	TLS.keyfield1 = C.ClaimId
			And TLS.keyfield2 = 'RFL'
			And TLS.keyfield3 = Case
									When IA.PolicyId = 910658 And IP.EligibilityGroupLabelCode = '005' Then 'LTA'
									When IA.PolicyId = 910658 Then 'LIS'
									When IA.PolicyId = 953338 Then 'LIS'
									When C.AdminAreaCode = 'LTD' Then 'LIS'
									When IA.PolicyId = 910660 Then 'UML'
									When IA.PolicyId = 910658 And IP.EligibilityGroupLabelCode = '005' Then 'STD'
									When IA.PolicyId = 630155 And IP.EligibilityGroupLabelCode = '100' Then 'UML'
									When TL.AdviceToPayServiceBenefitPercent = 100.00 Then 'S00'
									When TL.AdviceToPayServiceBenefitPercent = 80.00 Then 'S80'
									Else 'S00'
								End
		Where C.mapJobId = @intJobID
			And Case
					When (IA.PolicyId = 910658 And IP.EligibilityGroupLabelCode = '005') or IA.PolicyId = 910658 or IA.PolicyId = 953338 or C.AdminAreaCode = 'LTD' Then Replace (Convert(VarChar(10), DateAdd (mm,36,DateAdd (dd,1,CLI.LastWorkDate)), 101),'/','')
					Else Replace (Convert(VarChar(10), IsNull (DateAdd (dd,1,CT.DisabilityCertifyEndDate),DateAdd (dd,@AddDaysForERTWCalc,IsNull (CLI.DisabilityBeginDate, DateAdd (dd,1,CLI.LastWorkDate)))), 101),'/','')
				End Is Not Null
			And Not (		(IA.PolicyId = 910658 or IA.PolicyId = 953338 or C.AdminAreaCode = 'LTD')
						And (CLI.PrimaryDiagnosisCode Between '290' And '315' or CLI.PrimaryDiagnosisCode Like 'F%')
						And Case 
							When Ev.ConfirmedRTWDate Is Not Null Then Replace (Convert(VarChar(10), Ev.ConfirmedRTWDate, 101),'/','')
							When CSM.Description like '%RTW%' Then Replace (Convert(VarChar(10), Cast (CS.ClaimStatusEffectiveDate As Date), 101),'/','')
							When (C.AdminAreaCode = 'LTD' or IA.PolicyId In (910658,953338)) And CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode = 'TERM' Then Replace (Convert(VarChar(10), Cast (CS.ClaimStatusEffectiveDate As Date), 101),'/','')
						End Is Null)

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
		
----------------------------------------------------
/*		
		/*************************************************************************
		Write Detail Records - Claims RFL NPP
		*************************************************************************/	
		Set @varLogMsg = 'Write Detail Records - Claims RFL NPP'

		Insert Into DataIOGenericFMLA (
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
			Field20,
			Field30,
			Field31,
			Field60,
			Field49)
		Select
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DT',																													-- mapRecordType
			Null,																													-- mapActionCode
			Null,																													-- mapErrorCode
			D.KeyField1,																											-- KeyField1
			'RFLNPP',																												-- KeyField2
			D.KeyField3,																											-- KeyField3
			D.Field1,																												-- Record Type',
			RTrim (D.Field2),																										-- Employee ID'
			RTrim (D.Field3),																										-- Employee Name',
			D.Field4,																												-- Social Security Number',
			D.Field5,																												-- Original Leave Start Date',
			D.Field6,																												-- 'Action Code',
			D.Field7,																												-- 'Action Reason Code',
			D.Field8,																												-- 'Expected Return to Work Date',
			Replace (Convert(VarChar(10), Ev.ConfirmedRTWDate, 101),'/',''),														-- 'Actual Return to Work Date',
			D.Field10,																												-- 'Correction Indicator',
			D.Field11,																												-- 'Cancelation Indicator',
			IsNull (Replace (Convert(VarChar(10),Ev.ConfirmedRTWDate, 101),'/',''),D.Field59),										-- 'Action/Reason Effective Date',
			D.Field13,																												-- 'Case Number',
			D.Field14,																												-- 'Category Minor',
			D.Field15,																												-- 'Original Start Date',
			D.Field16,																												-- 'Work State'
			D.Field17,
			D.Field20,
			Field30,
			D.Field31,
			Field60,
			@varLogMsg
		From DataIOGenericFMLA D
		Inner Join #TmpAllNPP NPPAll
			On	NPPAll.ClaimId = D.KeyField1
			And DateAdd (dd,1, NPPAll.NPPEndDate) > Cast (Stuff (Stuff(D.Field12,3,0,'/'),6,0,'/') As Date)
		Left Join DataIOFMLEvent Ev
			On	Ev.mapJobId = D.mapJobId
			And	Ev.EventID = D.Field13
			And Ev.RTWDateTypeCode = 'C'
			And EV.RTWDate > NPPAll.NPPEndDate
		Where D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field6 = 'RFL'
			And D.Field20 = 'C'
			And D.Field7 Not In ('PTO','UNX','STP')


		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
*/
----------------------------------------------------
		/*************************************************************************
		Write Detail Records - Claims LOA STP
		*************************************************************************/	
		Set @varLogMsg = 'Write Detail Records - Claims LOA STP'

		Insert Into DataIOGenericFMLA (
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
			Field20,
			Field49)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DT',																													-- mapRecordType
			Null,																													-- mapActionCode
			Null,																													-- mapErrorCode
			D.KeyField1,																											-- KeyField1
			'LOA',																													-- KeyField2
			'STP',																													-- KeyField3
			D.Field1,																												-- Record Type',
			RTrim (D.Field2),																										-- Employee ID'
			RTrim (D.Field3),																										-- Employee Name',
			D.Field4,																												-- Social Security Number',
			D.Field5,																												-- Original Leave Start Date',
			'LOA',																													-- 'Action Code',
			'STP',																													-- 'Action Reason Code',
			D.Field8,																												-- 'Expected Return to Work Date',
			Null,																													-- 'Actual Return to Work Date',
			'N',																													-- 'Correction Indicator',
			Case
				When D.Field31 Is Null Then 'Y'
				When Cast (Stuff (stuff(d.Field8,3,0,'/'),6,0,'/') As Date) > @dRunDate Then 'Y'
				When D.Field11 = 'Y' Then 'Y'
				When Cast (Stuff (stuff(DRFL.Field9,3,0,'/'),6,0,'/') As Date) < Cast (Stuff (stuff(D.Field8,3,0,'/'),6,0,'/') As Date)  Then 'Y'
				Else 'N'
			End,																													-- 'Cancellation Indicator',
			IsNull (D.Field9,D.Field8),																								-- 'Action/Reason Effective Date',
			D.Field13,																												-- 'Case Number',
			D.Field14,																												-- 'Category Minor',
			D.Field15,																												-- 'Original Start Date',
			D.Field16,																												-- 'Work State'
			D.Field17,
			D.Field20,
			@varLogMsg
		From DataIOGenericFMLA D
		Inner Join DataIOGenericFMLA DRFL
			On	DRFL.mapJobId = D.mapJobId
			And DRFL.mapRecordType = 'DT'
			And DRFL.Keyfield1 = D.Keyfield1
			And DRFL.Field6 = 'RFL' 
			And DRFL.Field7 = D.Field7
		Where D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field6 = 'PLA'
			And D.Field7 = 'S00'

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
		/*************************************************************************
		Write Detail Records - Claims STP RFL 
		*************************************************************************/	
		Set @varLogMsg = 'Write Detail Records - Claims STP RFL'

		Insert Into DataIOGenericFMLA (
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
			Field20,
			Field49)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DT',																													-- mapRecordType
			Null,																													-- mapActionCode
			Null,																													-- mapErrorCode
			D.KeyField1,																											-- KeyField1
			'RFL',																													-- KeyField2
			'STP',																													-- KeyField3
			D.Field1,																												-- Record Type',
			RTrim (D.Field2),																										-- Employee ID'
			RTrim (D.Field3),																										-- Employee Name',
			D.Field4,																												-- Social Security Number',
			D.Field5,																												-- Original Leave Start Date',
			'RFL',																													-- 'Action Code',
			'STP',																													-- 'Action Reason Code',
			D.Field8,																												-- 'Expected Return to Work Date',
			DRFL.Field9,																											-- 'Actual Return to Work Date',
			'N',																													-- 'Correction Indicator',
			Case
				When D.Field31 Is Null Then 'Y'
				When Cast (Stuff (stuff(d.Field8,3,0,'/'),6,0,'/') As Date) > @dRunDate Then 'Y'
				When D.Field11 = 'Y' Then 'Y'
				When Cast (Stuff (stuff(DRFL.Field9,3,0,'/'),6,0,'/') As Date) < Cast (Stuff (stuff(D.Field8,3,0,'/'),6,0,'/') As Date)  Then 'Y'
				Else 'N'
			End,																													-- 'Cancellation Indicator',
			DRFL.Field12,																											-- 'Action/Reason Effective Date',
			D.Field13,																												-- 'Case Number',
			D.Field14,																												-- 'Category Minor',
			D.Field15,																												-- 'Original Start Date',
			D.Field16,																												-- 'Work State'
			D.Field17,
			D.Field20,
			@varLogMsg
		From DataIOGenericFMLA D
		Inner Join DataIOGenericFMLA DRFL
			On	DRFL.mapJobId = D.mapJobId
			And DRFL.mapRecordType = 'DT'
			And DRFL.Keyfield1 = D.Keyfield1
			And DRFL.Field6 = 'RFL' 
			And DRFL.Field7 = D.Field7
			And DRFL.Field9 Is Not Null
		Where D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field6 = 'PLA'
			And D.Field7 = 'S00'

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Write Detail Records - Claims UNX
		*************************************************************************/	
		Set @varLogMsg = 'Write Detail Records - Claims UNX'

		Select *
		Into #DataIOGenericClaimsUNX
		From DataIOGenericFMLA
		Where	mapJobId = @intJobID
			And mapRecordType = 'DT'

		Create Index Idx On #DataIOGenericClaimsUNX (mapJobId,mapRecordType,KeyField1,Field6)

		Insert Into DataIOGenericFMLA (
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
			Field20,
			Field30,
			Field31,
			Field32,
			Field49)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DT',																													-- mapRecordType
			Null,																													-- mapActionCode
			Null,																													-- mapErrorCode
			C.ClaimId,																												-- KeyField1
			C.ClaimId,																												-- KeyField2
			C.ClaimId,																												-- KeyField3
			'D',																													-- Record Type',
			RTrim (IsNull (TCSDemo.EmployeeID,ICI.EmployeeID)),																		-- Employee ID',
			Rtrim (Rtrim (ME.NameLast) + ', ' + Rtrim (ME.NameFirst) + ' ' + Left (ME.NameMiddle,1)),								-- Employee Name',
			'000000000',																											-- Social Security Number',
			Replace (Convert(VarChar(10), IsNull (CLI.DisabilityBeginDate, DateAdd (dd,1,CLI.LastWorkDate)), 101),'/',''),			-- 'Original Leave Start Date',
			'LOA',																													-- 'Action Code',
			'UNX',																													-- 'Action Reason Code',
			Case
				When (IA.PolicyId = 910658 And IP.EligibilityGroupLabelCode = '005') or IA.PolicyId = 910658 or IA.PolicyId = 953338 or C.AdminAreaCode = 'LTD' Then Replace (Convert(VarChar(10), DateAdd (mm,36,DateAdd (dd,1,CLI.LastWorkDate)), 101),'/','')
				Else Replace (Convert(VarChar(10), IsNull (DateAdd (dd,1,CT.DisabilityCertifyEndDate),DateAdd (dd,@AddDaysForERTWCalc,IsNull (CLI.DisabilityBeginDate, DateAdd (dd,1,CLI.LastWorkDate)))), 101),'/','')
			End,																													-- 'Expected Return to Work Date',
			Null,																													-- 'Actual Return to Work Date',
			'N',																													-- Correction Indicator',
			Case
				When	Ev.ConfirmedRTWDate Is Not Null
					And IsNull (Ev.ConfirmedRTWDate,Cast ('1900-01-01' As DateTime)) >=	Case
																						When (	IA.PolicyId = 910658 And IP.EligibilityGroupLabelCode = '005') 
																							  or IA.PolicyId = 910658 or IA.PolicyId = 953338 or C.AdminAreaCode = 'LTD' Then DateAdd (mm,36,DateAdd (dd,1,CLI.LastWorkDate))
																						Else IsNull (DateAdd (dd,1,CT.DisabilityCertifyEndDate),DateAdd (dd,@AddDaysForERTWCalc,IsNull (CLI.DisabilityBeginDate, DateAdd (dd,1,CLI.LastWorkDate))))
																					End Then 'N'
				When Ev.ConfirmedRTWDate Is Not Null Then 'Y'
				When DLTD.KeyField1 Is Not Null
				And Case
						When IA.PolicyId = 910658 or IA.PolicyId = 953338 or C.AdminAreaCode = 'LTD' Then Replace (Convert(VarChar(10), DateAdd (mm,36,DateAdd (dd,1,CLI.LastWorkDate)), 101),'/','')
						Else Replace (Convert(VarChar(10), DateAdd (dd,1,CT.DisabilityCertifyEndDate), 101),'/','')
					End <> DLTD.Field12 
				And DLTD.Field5 = Replace (Convert(VarChar(10), IsNull (CLI.DisabilityBeginDate, DateAdd (dd,1,CLI.LastWorkDate)), 101),'/','') Then 'N'
				When DLTD.KeyField1 Is Not Null Then 'Y'
				When CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode = 'MUERR' Then 'Y'
				When ClaimStatusEventCode = 'CL' And ClaimStatusTypeCode = 'DENIAL' And ClaimStatusReasonCode = '191' Then 'Y'
				When (C.AdminAreaCode = 'LTD' or IA.PolicyId In (910658,953338)) And CSM.Description like '%RTW%' Then 'Y'
				Else 'N'
			End,																													-- 'Cancellation Indicator',
			Case
				When CSM.TypeCode = 'Denial' Then
					Case
						When IA.PolicyId = 910658 Then Replace (Convert(VarChar(10), DateAdd(d, 1, IsNull (LCC.UserEliminationPeriodEndDate,LCC.PlanEliminationPeriodEndDate)), 101),'/','')
						When IA.PolicyId = 630155 And IP.EligibilityGroupLabelCode = '100' Then Replace (Convert(VarChar(10), DateAdd(d, 1, IsNull (LCC.UserEliminationPeriodEndDate,LCC.PlanEliminationPeriodEndDate)), 101),'/','')
						When C.AdminAreaCode = 'LTD' Then Replace (Convert(VarChar(10), DateAdd(d, 1, IsNull (LCC.UserEliminationPeriodEndDate,LCC.PlanEliminationPeriodEndDate)), 101),'/','')

						Else Replace (Convert(VarChar(10), IsNull (DateAdd (dd,7,CLI.DisabilityBeginDate), DateAdd (dd,8,CLI.LastWorkDate)), 101),'/','')
					End
				Else Case
						When (C.AdminAreaCode = 'LTD' or IA.PolicyId In (910658,953338)) And CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode = 'TERM' Then Replace (Convert(VarChar(10), Cast (CS.ClaimStatusEffectiveDate As Date), 101),'/','')
						When IA.PolicyId = 910658 or IA.PolicyId = 953338 or C.AdminAreaCode = 'LTD' Then Replace (Convert(VarChar(10), DateAdd (mm,36,DateAdd (dd,1,CLI.LastWorkDate)), 101),'/','')
						Else IsNull (DRFL.Field12,Replace (Convert(VarChar(10), Coalesce (DateAdd (dd,1,CT.DisabilityCertifyEndDate), CLI.DisabilityBeginDate, DateAdd (dd,1,CLI.LastWorkDate)), 101),'/',''))
					End
			End,																													-- 'Action/Reason Effective Date',
			IsNull (Ev.EventID,C.ClaimId),																							-- 'Case Number',
			Null,																													-- 'Category Minor',
			Null,																													-- 'Original Start Date',
			Case
				When C.AdminAreaCode In ('STD','SIS') And TCSDemo.WorkStateProvince In ('CA', 'NJ', 'HI', 'RI') Then TCSDemo.WorkStateProvince 
			End,																													-- ' Work State'
			Replace (ME.SSN,'-',''),
			'C',
			Case
				When CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode = 'MUERR' Then 'MUERR'
				When ClaimStatusEventCode = 'CL' And ClaimStatusTypeCode = 'DENIAL' And ClaimStatusReasonCode = '191' Then 'MUERR'
			End,
			Case
				When	IA.PolicyId = 910658
					or	IA.PolicyId = 953338
					or	C.AdminAreaCode = 'LTD' Then Null
				When CT.DisabilityCertifyEndDate Is Null Then 1
			End,																													-- Calculated Expected RTW
			Case When Ev.ConfirmedRTWDate Is Not Null Then 1 End,
			@varLogMsg
		From DataIOClaim C
		Inner Join DataIOClaimantInfo CLI
			On	CLI.SubscriberID = C.SubscriberID
			And CLI.ClaimID = C.ClaimID
			And CLI.mapJobID = C.mapJobID
		Left Join #TmpCertThrough CT
			On CT.ClaimId = C.ClaimId
		Inner Join DataIOMember ME
			On	C.SubscriberID = ME.SubscriberID
			And C.mapJobID = ME.mapJobID
		Left Join DataIOTCSDemo TCSDemo
			On	TCSDemo.mapJobID = ME.mapJobId
			And	TCSDemo.EmployeeTaxpayerID = Replace (ME.SSN,'-','')
		Left Outer Join DataIOClaimStatus CS
			On	CS.ClaimId = C.ClaimId
			And	CS.mapJobId = C.mapJobID
			And Cast (CS.BeginRowDate As Date)<= @dRunDate
			And Cast (CS.EndRowDate As Date)>= @dRunDate
			And CS.BeginRowDate = (Select Max (CS2.BeginRowDate)
								From DataIOClaimStatus CS2
								Where	CS2.ClaimId = C.ClaimId
									And	CS2.mapJobId = C.mapJobID
									And Cast (CS2.BeginRowDate As Date)<= @dRunDate
									And Cast (CS2.EndRowDate As Date)>= @dRunDate)
		Left Join DataIOInsuredClaimInfo ICI
			On	ICI.mapJobID = C.mapJobID
			And ICI.ClaimID = C.ClaimID
		Inner Join DataIOIndividualAgreement IA
			On	IA.mapJobId = C.mapJobId
			And IA.ClaimId = C.ClaimId
		Inner Join #TmpRTWDates Ev
			On Ev.ClaimId = C.ClaimId
		Left Join DataIOFMLLEave Lv
			On	Lv.mapJobId = C.mapJobId
			And	Lv.EventID = Ev.EventId
		Left Outer Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = C.mapJobId
			And CL.ClassificationID = Lv.ClassificationID
		Left Join DataIOIndividualPlan IP
			On IP.mapJobID = C.mapJobID
			And IP.ClaimID = C.ClaimID
		Left Join (Select	D.Keyfield1,
							Max (Cast (Stuff (stuff(d.Field12,3,0,'/'),6,0,'/') As Date)) As EffectiveDate
					From #DataIOGenericClaimsUNX D
					Where	D.mapJobId = @intJobId
						And D.mapRecordType = 'DT'
						And D.KeyField2 = 'RFL'
					Group By KeyField1) DIO
			On	DIO.KeyField1 = C.ClaimId
		Left Join #DataIOGenericClaimsUNX DRFL
			On	DRFL.mapJobId = C.mapJobId
			And DRFL.mapRecordType = 'DT'
			And DRFL.KeyField1 = C.ClaimId
			And DRFL.Field6 = 'RFL'
			And Cast (Stuff (stuff(DRFL.Field12,3,0,'/'),6,0,'/') As Date) = (Select Max (Cast (Stuff (stuff(DRFL2.Field12,3,0,'/'),6,0,'/') As Date) )
																				From #DataIOGenericClaimsUNX DRFL2
																							Where DRFL2.mapJobId = C.mapJobId
																							And DRFL2.mapRecordType = 'DT'
																							And DRFL2.KeyField1 = C.ClaimId
																							And DRFL2.Field6 = 'RFL')
		Left Join #DataIOGenericClaimsUNX DLTD
			On	DLTD.mapJobId = @intJobID
			And DLTD.mapRecordType = 'DT'
			And DLTD.KeyField1 <> C.ClaimId
			And DLTD.Field2 = RTrim (IsNull (TCSDemo.EmployeeID,ICI.EmployeeID))
			And DLTD.Field7 In ('LIS','LTD')
			And IsDate ((Stuff (stuff(DLTD.Field12 ,3,0,'/'),6,0,'/'))) = 1
			And Cast (Stuff (stuff(DLTD.Field12 ,3,0,'/'),6,0,'/') As Date) = Case
				When IA.PolicyId = 910658 or IA.PolicyId = 953338 or C.AdminAreaCode = 'LTD' Then DateAdd (mm,36,DateAdd (dd,1,CLI.LastWorkDate))
				Else Coalesce (Cast (Stuff (stuff(DRFL.Field12,3,0,'/'),6,0,'/') As Date), DateAdd (dd,1,CT.DisabilityCertifyEndDate), CLI.DisabilityBeginDate, DateAdd (dd,1,CLI.LastWorkDate))
			End
		Inner Join carOCIClaimStatusMapping CSM
			On		CSM.Typecode = CS.ClaimStatusTypeCode
			And ReasonCode = CS.ClaimStatusReasonCode
		Left Join #TmpNpp NPP
			On NPP.ClaimId = C.ClaimId
		Left Join DataIOLTDClaimCoverage LCC
			On	LCC.mapJobId = C.mapJobId
			And LCC.ClaimId = C.ClaimId
		Where C.mapJobId = @intJobID
			And NPP.ClaimId Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
	
		/*************************************************************************
		Write Detail Records - Claims RFL UNX
		*************************************************************************/	
		Set @varLogMsg = 'Write Detail Records - Claims RFL UNX'

		Select *
		Into #DataIOGenericFMLAUNX
		From DataIOGenericFMLA
		Where	mapJobId = @intJobID
			And mapRecordType = 'DT'

		Create Index Idx On #DataIOGenericFMLAUNX (mapJobId, mapRecordType, KeyField1, Field6)

		Insert Into DataIOGenericFMLA (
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
			Field20,
			Field30,
			Field31,
			Field32,
			Field60,
			Field49)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DT',																													-- mapRecordType
			Null,																													-- mapActionCode
			Null,																													-- mapErrorCode
			C.ClaimId,																												-- KeyField1
			C.ClaimId,																												-- KeyField2
			C.ClaimId,																												-- KeyField3
			'D',																													-- Record Type',
			RTrim (IsNull (TCSDemo.EmployeeID,ICI.EmployeeID)),																		-- Employee ID',
			Rtrim (Rtrim (ME.NameLast) + ', ' + Rtrim (ME.NameFirst) + ' ' + Left (ME.NameMiddle,1)),								-- Employee Name',
			'000000000',																											-- Social Security Number',
			Replace (Convert(VarChar(10), IsNull (CLI.DisabilityBeginDate, DateAdd (dd,1,CLI.LastWorkDate)), 101),'/',''),			-- 'Original Leave Start Date',
			'RFL',																													-- 'Action Code',
			'UNX',																													-- 'Action Reason Code',
			Case
				When (IA.PolicyId = 910658 or IA.PolicyId = 953338 or C.AdminAreaCode = 'LTD') Then Replace (Convert(VarChar(10), DateAdd (mm,36,DateAdd (dd,1,CLI.LastWorkDate)), 101),'/','')
				Else Replace (Convert(VarChar(10), IsNull (DateAdd (dd,1,CT.DisabilityCertifyEndDate),DateAdd (dd,@AddDaysForERTWCalc,IsNull (CLI.DisabilityBeginDate, DateAdd (dd,1,CLI.LastWorkDate)))), 101),'/','')
			End,																													-- 'Expected Return to Work Date',
			Case 
				When Ev.ConfirmedRTWDate Is Not Null Then Replace (Convert(VarChar(10), Ev.ConfirmedRTWDate, 101),'/','')
			End,																													-- 'Actual Return to Work Date',
			'N',																													-- Correction Indicator',
			Case
				When	Ev.ConfirmedRTWDate Is Not Null
					And IsNull (Ev.ConfirmedRTWDate,Cast ('1900-01-01' As Date)) >	Case
																						When (	IA.PolicyId = 910658 And IP.EligibilityGroupLabelCode = '005') 
																							  or IA.PolicyId = 910658 or IA.PolicyId = 953338 or C.AdminAreaCode = 'LTD' Then DateAdd (mm,36,DateAdd (dd,1,CLI.LastWorkDate))
																						Else IsNull (DateAdd (dd,1,CT.DisabilityCertifyEndDate),DateAdd (dd,@AddDaysForERTWCalc,IsNull (CLI.DisabilityBeginDate, DateAdd (dd,1,CLI.LastWorkDate))))
																					End Then 'N'
				When Ev.ConfirmedRTWDate Is Not Null Then 'Y'
				When CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode = 'MUERR' Then 'Y'
				When ClaimStatusEventCode = 'CL' And ClaimStatusTypeCode = 'DENIAL' And ClaimStatusReasonCode = '191' Then 'Y'
				When DFML.Field11 Is Not Null Then DFML.Field11
				Else 'N'
			End,																													-- 'Cancellation Indicator',
			Case 
				When Ev.ConfirmedRTWDate Is Not Null Then Replace (Convert(VarChar(10), Ev.ConfirmedRTWDate, 101),'/','')
				When DFML.KeyField1 Is Not Null Then DFML.Field5
				Else DLTD.Field12
			End,																													-- 'Action/Reason Effective Date',
			IsNull (Ev.EventID,C.ClaimId),																							-- 'Case Number',
			Null,																													-- 'Category Minor',
			Null,																													-- 'Original Start Date',
			Case
				When C.AdminAreaCode In ('STD','SIS') And TCSDemo.WorkStateProvince In ('CA', 'NJ', 'HI', 'RI') Then TCSDemo.WorkStateProvince 
			End,																													-- ' Work State'
			Replace (ME.SSN,'-',''),
			'C',
			Case
				When CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode = 'MUERR' Then 'MUERR'
				When ClaimStatusEventCode = 'CL' And ClaimStatusTypeCode = 'DENIAL' And ClaimStatusReasonCode = '191' Then 'MUERR'
			End,
			Case
				When	IA.PolicyId = 910658
					or	IA.PolicyId = 953338
					or	C.AdminAreaCode = 'LTD' Then Null
				When CT.DisabilityCertifyEndDate Is Null Then 1
			End,																													-- Calculated Expected RTW
			Case When Ev.ConfirmedRTWDate Is Not Null Then 1 End,
			Case 
				When Ev.ConfirmedRTWDate Is Not Null Then Replace (Convert(VarChar(10), Ev.ConfirmedRTWDate, 101),'/','')
				When DFML.KeyField1 Is Not Null Then DFML.Field5
				Else DLTD.Field12
			End,																													-- 'Action/Reason Effective Date',
			@varLogMsg
		From DataIOClaim C
		Inner Join DataIOClaimantInfo CLI
			On	CLI.SubscriberID = C.SubscriberID
			And CLI.ClaimID = C.ClaimID
			And CLI.mapJobID = C.mapJobID
		Left Join #TmpCertThrough CT
			On CT.ClaimId = C.ClaimId
		Inner Join DataIOMember ME
			On	C.SubscriberID = ME.SubscriberID
			And C.mapJobID = ME.mapJobID
		Left Join DataIOTCSDemo TCSDemo
			On	TCSDemo.mapJobID = ME.mapJobId
			And	TCSDemo.EmployeeTaxpayerID = Replace (ME.SSN,'-','')
		Left Outer Join DataIOClaimStatus CS
			On	CS.ClaimId = C.ClaimId
			And	CS.mapJobId = C.mapJobID
			And Cast (CS.BeginRowDate As Date)<= @dRunDate
			And Cast (CS.EndRowDate As Date)>= @dRunDate
			And CS.BeginRowDate = (Select Max (CS2.BeginRowDate)
								From DataIOClaimStatus CS2
								Where	CS2.ClaimId = C.ClaimId
									And	CS2.mapJobId = C.mapJobID
									And Cast (CS2.BeginRowDate As Date)<= @dRunDate
									And Cast (CS2.EndRowDate As Date)>= @dRunDate)
		Left Join DataIOInsuredClaimInfo ICI
			On	ICI.mapJobID = C.mapJobID
			And ICI.ClaimID = C.ClaimID
		Inner Join DataIOIndividualAgreement IA
			On	IA.mapJobId = C.mapJobId
			And IA.ClaimId = C.ClaimId
		Inner Join #TmpRTWDates Ev
			On Ev.ClaimId = C.ClaimId
		Left Join DataIOFMLLEave Lv
			On	Lv.mapJobId = C.mapJobId
			And	Lv.EventID = Ev.EventID
		Left Outer Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = C.mapJobId
			And CL.ClassificationID = Lv.ClassificationID
		Left Join DataIOIndividualPlan IP
			On IP.mapJobID = C.mapJobID
			And IP.ClaimID = C.ClaimID
		Left Join (Select	D.Keyfield1,
							Max (Cast (Stuff (stuff(d.Field12,3,0,'/'),6,0,'/') As Date)) As EffectiveDate
					From #DataIOGenericFMLAUNX D
					Where	D.mapJobId = @intJobId
						And D.KeyField2 = 'RFL'
					Group By KeyField1) DIO
			On	DIO.KeyField1 = C.ClaimId
		Left Join #DataIOGenericFMLAUNX DRFL
			On	DRFL.mapJobId = C.mapJobId
			And DRFL.mapRecordType = 'DT'
			And DRFL.KeyField1 = C.ClaimId
			And DRFL.Field6 = 'RFL'
			And Cast (Stuff (stuff(DRFL.Field12,3,0,'/'),6,0,'/') As Date) = (Select Max (Cast (Stuff (stuff(DRFL2.Field12,3,0,'/'),6,0,'/') As Date) )
																				From #DataIOGenericFMLAUNX DRFL2
																							Where DRFL2.mapJobId = C.mapJobId
																							And DRFL2.mapRecordType = 'DT'
																							And DRFL2.KeyField1 = C.ClaimId
																							And DRFL2.Field6 = 'RFL')
		Left Join #DataIOGenericFMLAUNX DLTD
			On	DLTD.mapJobId = C.mapJobId
			And DLTD.mapRecordType = 'DT'
			And DLTD.KeyField1 <> C.ClaimId
			And DLTD.Field2 = RTrim (IsNull (TCSDemo.EmployeeID,ICI.EmployeeID))
			And DLTD.Field6 = 'LOA'
			And DLTD.Field7 In ('LIS','LTD')
			And Cast (Stuff (stuff(DLTD.Field12 ,3,0,'/'),6,0,'/') As Date) > Case
				When IA.PolicyId = 910658 or IA.PolicyId = 953338 or C.AdminAreaCode = 'LTD' Then DateAdd (mm,36,DateAdd (dd,1,CLI.LastWorkDate))
				Else Coalesce (Cast (Stuff (stuff(DRFL.Field12,3,0,'/'),6,0,'/') As Date), DateAdd (dd,1,CT.DisabilityCertifyEndDate), CLI.DisabilityBeginDate, DateAdd (dd,1,CLI.LastWorkDate))
			End
			And Not (DLTD.Field11 = 'Y' And C.ClaimId = 105619202)
		Left Join #DataIOGenericFMLAUNX DFML
			On	DFML.mapJobId = C.mapJobId
			And DFML.mapRecordType = 'DT'
			And DFML.Field2 = RTrim (IsNull (TCSDemo.EmployeeID,ICI.EmployeeID))
			And DFML.KeyField1 <> C.ClaimId
			And DFML.KeyField2 In ('LOA','PLA')
			And DFML.KeyField3 Not Like 'UNX%'
			And DFML.KeyField3 <> 'STP'
			And DFML.Field20 = 'L'
			And DLTD.KeyField1 Is Null
			And  Cast (Stuff (stuff(DFML.Field5 ,3,0,'/'),6,0,'/') As Date) = (Select Min ( Cast (Stuff (stuff(DFML2.Field5 ,3,0,'/'),6,0,'/') As Date))
																				From #DataIOGenericFMLAUNX DFML2
																				Where	DFML2.mapJobId = C.mapJobId
																					And DFML2.mapRecordType = 'DT'
																					And DFML2.Field2 = RTrim (IsNull (TCSDemo.EmployeeID,ICI.EmployeeID))
																					And DFML2.KeyField2 In ('LOA','PLA')
																					And DFML2.KeyField3 Not Like 'UNX%'
																					And DFML2.KeyField3 <> 'STP'
																					And DFML2.Field20 = 'L')
		Inner Join carOCIClaimStatusMapping CSM
			On		CSM.Typecode = CS.ClaimStatusTypeCode
			And ReasonCode = CS.ClaimStatusReasonCode
		Where C.mapJobId = @intJobID
			And (	Case
							When IA.PolicyId = 910658 or IA.PolicyId = 953338 or C.AdminAreaCode = 'LTD' Then Replace (Convert(VarChar(10), DateAdd (mm,36,DateAdd (dd,1,CLI.LastWorkDate)), 101),'/','')
							Else Replace (Convert(VarChar(10), IsNull (DateAdd (dd,1,CT.DisabilityCertifyEndDate),DateAdd (dd,@AddDaysForERTWCalc,IsNull (CLI.DisabilityBeginDate, DateAdd (dd,1,CLI.LastWorkDate)))), 101),'/','')
					End <> DLTD.Field12 
				 or DFML.Keyfield1 Is Not Null)
			And (   Cast (Stuff (stuff(DFML.Field5 ,3,0,'/'),6,0,'/') As Date) > Case
																					When IA.PolicyId = 910658 or IA.PolicyId = 953338 or C.AdminAreaCode = 'LTD' Then DateAdd (mm,36,DateAdd (dd,1,CLI.LastWorkDate))
																					Else Coalesce (Cast (Stuff (stuff(DRFL.Field12,3,0,'/'),6,0,'/') As Date), DateAdd (dd,1,CT.DisabilityCertifyEndDate), CLI.DisabilityBeginDate, DateAdd (dd,1,CLI.LastWorkDate))
																				End
				or Ev.ConfirmedRTWDate Is Not Null
				or DLTD.KeYfield1 Is Not Null)

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Write Detail Records - Claim LOA UNX - Cancelled Claims
		*************************************************************************/	
		Set @varLogMsg = 'Write Detail Records - Claim LOA UNX - Cancelled Claims'

		Insert Into DataIOGenericFMLA (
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
			Field20,
			Field31,
			Field49)
		Select
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DT',																													-- mapRecordType
			Null,																													-- mapActionCode
			Null,																													-- mapErrorCode
			D.KeyField1,																											-- KeyField1
			'LOA',																													-- KeyField2
			'UNX',																													-- KeyField3
			D.Field1,																												-- Record Type',
			RTrim (D.Field2),																										-- Employee ID'
			RTrim (D.Field3),																										-- Employee Name',
			D.Field4,																												-- Social Security Number',
			D.Field5,																												-- Original Leave Start Date',
			'LOA',																													-- 'Action Code',
			'UNX',																													-- 'Action Reason Code',
			D.Field8,																												-- 'Expected Return to Work Date',
			Null,																													-- 'Actual Return to Work Date',
			'N',																													-- 'Correction Indicator',
			'N',																													-- 'Cancelation Indicator',
			DPLA.Field12,																											-- 'Action/Reason Effective Date',
			D.Field13,																												-- 'Case Number',
			D.Field14,																												-- 'Category Minor',
			D.Field15,																												-- 'Original Start Date',
			D.Field16,																												-- 'Work State'
			D.Field17,
			D.Field20,
			D.Field31,
			@varLogMsg
		From DataIOGenericFMLA D
		Inner Join DataIOGenericFMLA DPLA
			On	DPLA.mapJobId = D.mapJobId
			And	DPLA.mapRecordType = D.mapRecordType
			And DPLA.mapDirectionFlag = D.mapDirectionFlag
			And	DPLA.KeyField1 = D.KeyField1
			And DPLA.Field6 = 'RFL'
			And DPLA.Field7 = 'PTO'
		Left Join DataIOGenericFMLA DUNX
			On	DUNX.mapJobId = D.mapJobId
			And	DUNX.mapRecordType = D.mapRecordType
			And DUNX.mapDirectionFlag = D.mapDirectionFlag
			And	DUNX.KeyField1 = D.KeyField1
			And DUNX.Field6 = 'LOA'
			And DUNX.Field7 = 'UNX'
		Where D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field6 = 'PLA'
			And D.Field7 = 'S00'
			And D.Field8 Is Null
			And D.Field11 = 'Y'
			And D.Field20 = 'C'
			And DUNX.KeyField1 Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Write Detail Records - Claims NPP
		*******************************************************************/
		Set @varLogMsg = 'Write Detail Records - Claims NPP'

		Insert Into DataIOGenericFMLA (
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
			Field20,
			Field30,
			Field31,
			Field49)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DT',																													-- mapRecordType
			Null,																													-- mapActionCode
			Null,																													-- mapErrorCode
			C.ClaimId,																												-- KeyField1
			C.ClaimId,																												-- KeyField2
			'NPP',																													-- KeyField3
			'D',																													-- Record Type
			RTrim (IsNull (TCSDemo.EmployeeID,ICI.EmployeeID)),																		-- Employee ID
			Rtrim (Rtrim (ME.NameLast) + ', ' + Rtrim (ME.NameFirst) + ' ' + Left (ME.NameMiddle,1)),								-- Employee Name
			'000000000',																											-- Social Security Number
			Replace (Convert(VarChar(10), DateAdd (dd,1,NPP.NPPEndDate), 101),'/',''),												-- Original Leave Start Date
			Case
				When IA.PolicyId = 910658 Then 'LOA'
				When C.AdminAreaCode = 'LTD' Then 'LOA'
				When IA.PolicyId = 953338 Then 'LOA'
				When IA.PolicyId = 910660 Then 'LOA'
				When IA.PolicyId = 630155 And IP.EligibilityGroupLabelCode = '100' Then 'LOA'
				When IA.PolicyId = 910658 And IP.EligibilityGroupLabelCode = '005' Then 'LOA'
				When TL.AdviceToPayServiceBenefitPercent = 100.00 Then 'PLA'
				When TL.AdviceToPayServiceBenefitPercent = 80.00 Then 'PLA'
				Else 'PLA'
			End,																													-- 'Action Code',
			Case
				When IA.PolicyId = 910658 And IP.EligibilityGroupLabelCode = '005' Then 'LTA'
				When IA.PolicyId = 910658 Then 'LIS'
				When IA.PolicyId = 953338 Then 'LIS'
				When C.AdminAreaCode = 'LTD' Then 'LIS'
				When IA.PolicyId = 910660 Then 'UML'
				When IA.PolicyId = 910658 And IP.EligibilityGroupLabelCode = '005' Then 'STD'
				When IA.PolicyId = 630155 And IP.EligibilityGroupLabelCode = '100' Then 'UML'
				When TL.AdviceToPayServiceBenefitPercent = 100.00 Then 'S00'
				When TL.AdviceToPayServiceBenefitPercent = 80.00 Then 'S80'
				Else 'S00'
			End,																													-- 'Action Reason Code',
			Case
				When	IA.PolicyId = 910658
					or	IA.PolicyId = 953338
					or	C.AdminAreaCode = 'LTD' Then Replace (Convert(VarChar(10), DateAdd (mm,36,DateAdd (dd,1,NPP.NPPEndDate)), 101),'/','')
				Else Replace (Convert(VarChar(10), IsNull (DateAdd (dd,1,CT.DisabilityCertifyEndDate),DateAdd (dd,@AddDaysForERTWCalc,IsNull (CLI.DisabilityBeginDate, DateAdd (dd,1,CLI.LastWorkDate)))), 101),'/','')
			End,																													-- 'Expected Return to Work Date',
			Null,																													-- 'Actual Return to Work Date',
			'N',																													-- Correction Indicator',
			Case
				When CSM.TypeCode = 'Denial' Then 'Y' 
				When CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode = 'MUERR' Then 'Y'
				When ClaimStatusEventCode = 'CL' And ClaimStatusTypeCode = 'DENIAL' And ClaimStatusReasonCode = '191' Then 'Y'
				Else 'N'
			End,																													-- 'Cancellation Indicator',
			Replace (Convert(VarChar(10),DateAdd (dd,1,NPP.NPPEndDate), 101),'/',''),												-- 'Action/Reason Effective Date',
			IsNull (Ev.EventID,C.ClaimId),																							-- 'Case Number',
			Null,																													-- 'Category Minor',
			Null,																													-- 'Original Start Date',
			Case
				When C.AdminAreaCode In ('STD','SIS') And TCSDemo.WorkStateProvince In ('CA', 'NJ', 'HI', 'RI') Then TCSDemo.WorkStateProvince 
			End,																													-- ' Work State'
			Replace (ME.SSN,'-',''),
			'C',
			Case
				When CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode = 'MUERR' Then 'MUERR'
				When ClaimStatusEventCode = 'CL' And ClaimStatusTypeCode = 'DENIAL' And ClaimStatusReasonCode = '191' Then 'MUERR'
			End,
			Case
				When	IA.PolicyId = 910658
					or	IA.PolicyId = 953338
					or	C.AdminAreaCode = 'LTD' Then Null
				When CT.DisabilityCertifyEndDate Is Null Then 1
			End,																													-- Calculated Expected RTW
			@varLogMsg
		From DataIOClaim C
		Inner Join DataIOClaimantInfo CLI
			On	CLI.SubscriberID = C.SubscriberID
			And CLI.ClaimID = C.ClaimID
			And CLI.mapJobID = C.mapJobID
		Left Join #TmpCertThrough CT
			On CT.ClaimId = C.ClaimId
		Inner Join DataIOMember ME
			On	C.SubscriberID = ME.SubscriberID
			And C.mapJobID = ME.mapJobID
		Left Join DataIOTCSDemo TCSDemo
			On	TCSDemo.mapJobID = ME.mapJobId
			And	TCSDemo.EmployeeTaxpayerID = Replace (ME.SSN,'-','')
		Left Outer Join DataIOClaimStatus CS
			On	CS.ClaimId = C.ClaimId
			And	CS.mapJobId = C.mapJobID
			And Cast (CS.BeginRowDate As Date)<= @dRunDate
			And Cast (CS.EndRowDate As Date)>= @dRunDate
			And CS.BeginRowDate = (Select Max (CS2.BeginRowDate)
								From DataIOClaimStatus CS2
								Where	CS2.ClaimId = C.ClaimId
									And	CS2.mapJobId = C.mapJobID
									And Cast (CS2.BeginRowDate As Date)<= @dRunDate
									And Cast (CS2.EndRowDate As Date)>= @dRunDate)
		Left Join DataIOInsuredClaimInfo ICI
			On	ICI.mapJobID = C.mapJobID
			And ICI.ClaimID = C.ClaimID
		Inner Join DataIOIndividualAgreement IA
			On	IA.mapJobId = C.mapJobId
			And IA.ClaimId = C.ClaimId
		Inner Join #TmpRTWDates Ev
			On Ev.ClaimId = C.ClaimId
		Left Join DataIOFMLLEave Lv
			On	Lv.mapJobId = C.mapJobId
			And	Lv.EventID = Ev.EventId
		Left Outer Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = C.mapJobId
			And CL.ClassificationID = Lv.ClassificationID
		Left Join #TierList TL
			On TL.ClaimId = C.ClaimId
			And CT.DisabilityCertifyEndDate >= TL.BeginDate
		Left Join DataIOIndividualPlan IP
			On IP.mapJobID = C.mapJobID
			And IP.ClaimID = C.ClaimID
		Inner Join carOCIClaimStatusMapping CSM
			On		CSM.Typecode = CS.ClaimStatusTypeCode
			And ReasonCode = CS.ClaimStatusReasonCode
		Left Join DataIOLTDClaimCoverage LCC
			On	LCC.mapJobId = C.mapJobId
			And LCC.ClaimId = C.ClaimId
		Inner Join #TmpNpp NPP
			On NPP.ClaimId = C.ClaimId
		Where C.mapJobId = @intJobID
			And (	Case
						When IA.PolicyId = 910658 And IP.EligibilityGroupLabelCode = '005'  Then DateAdd(d, 1, IsNull (LCC.UserEliminationPeriodEndDate,LCC.PlanEliminationPeriodEndDate))
						When IA.PolicyId = 910658 Then DateAdd(d, 1, IsNull (LCC.UserEliminationPeriodEndDate,LCC.PlanEliminationPeriodEndDate))
						When IA.PolicyId = 953338 Then DateAdd(d, 1, IsNull (LCC.UserEliminationPeriodEndDate,LCC.PlanEliminationPeriodEndDate))
						When C.AdminAreaCode = 'LTD' Then DateAdd(d, 1, IsNull (LCC.UserEliminationPeriodEndDate,LCC.PlanEliminationPeriodEndDate))
						When TL.ClaimId Is Not Null Then '1900-01-01'
						When IA.PolicyId = 630155  And IP.EligibilityGroupLabelCode = '100' Then IsNull (DateAdd (dd,14,CLI.DisabilityBeginDate), DateAdd (dd,15,CLI.LastWorkDate))
						Else IsNull (DateAdd (dd,7,CLI.DisabilityBeginDate), DateAdd (dd,8,CLI.LastWorkDate))
					End <= DateAdd (dd,10,@dRunDate)
				or IA.PolicyId = 910660
				or (IA.PolicyId = 630155 And IP.EligibilityGroupLabelCode = '100')
				or TL.AdviceToPayServiceBenefitPercent = 100.00)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Write Detail Records - Claims RFL NPP
		*************************************************************************/	
		Set @varLogMsg = 'Write Detail Records - Claims RFL NPP'

		Insert Into DataIOGenericFMLA (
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
			Field20,
			Field30,
			Field31,
			Field60,
			Field49)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DT',																													-- mapRecordType
			Null,																													-- mapActionCode
			Null,																													-- mapErrorCode
			C.ClaimId,																												-- KeyField1
			'RFL',																													-- KeyField2
			'NPP',																													-- KeyField3
			'D',																													-- Record Type',
			RTrim (IsNull (TCSDemo.EmployeeID,ICI.EmployeeID)),																		-- Employee ID',
			Rtrim (Rtrim (ME.NameLast) + ', ' + Rtrim (ME.NameFirst) + ' ' + Left (ME.NameMiddle,1)),								-- Employee Name',
			'000000000',																											-- Social Security Number',
			Replace (Convert(VarChar(10), DateAdd (dd,1,NPP.NPPEndDate), 101),'/',''),												-- 'Original Leave Start Date',
			'RFL',																													-- 'Action Code',
			Case
				When IA.PolicyId = 910658 And IP.EligibilityGroupLabelCode = '005' Then 'LTA'
				When IA.PolicyId = 910658 Then 'LTA'
				When IA.PolicyId = 953338 Then 'LIS'
				When C.AdminAreaCode = 'LTD' Then 'LIS'
				When IA.PolicyId = 910660 Then 'UML'
				When IA.PolicyId = 910658 And IP.EligibilityGroupLabelCode = '005' Then 'STD'
				When IA.PolicyId = 630155 And IP.EligibilityGroupLabelCode = '100' Then 'UML'
				When TL.AdviceToPayServiceBenefitPercent = 100.00 Then 'S00'
				When TL.AdviceToPayServiceBenefitPercent = 80.00 Then 'S80'
				Else 'S00'
			End,																													-- 'Action Reason Code',
			Case
				When (IA.PolicyId = 910658 And IP.EligibilityGroupLabelCode = '005') or IA.PolicyId = 910658 or IA.PolicyId = 953338 or C.AdminAreaCode = 'LTD' Then Replace (Convert(VarChar(10), DateAdd (mm,36,DateAdd (dd,1,NPP.NPPEndDate)), 101),'/','')
				Else Replace (Convert(VarChar(10), IsNull (DateAdd (dd,1,CT.DisabilityCertifyEndDate),DateAdd (dd,@AddDaysForERTWCalc,IsNull (CLI.DisabilityBeginDate, DateAdd (dd,1,CLI.LastWorkDate)))), 101),'/','')
			End,																													-- 'Expected Return to Work Date',
			Case 
				When TL.AdviceToPayServiceBenefitPercent = 100.00 And TL80.ClaimId Is Not Null Then Null
				When Ev.ConfirmedRTWDate Is Not Null Then Replace (Convert(VarChar(10), Ev.ConfirmedRTWDate, 101),'/','')
				When (C.AdminAreaCode = 'LTD' or IA.PolicyId In (910658,953338)) And CSM.Description like '%RTW%' Then Replace (Convert(VarChar(10), Cast (CS.ClaimStatusEffectiveDate As Date), 101),'/','')
			End,																													-- 'Actual Return to Work Date',
			'N',																													-- Correction Indicator',
			Case
				When CSM.TypeCode = 'Denial' Then 'Y' 
				When CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode = 'MUERR' Then 'Y'
				When ClaimStatusEventCode = 'CL' And ClaimStatusTypeCode = 'DENIAL' And ClaimStatusReasonCode = '191' Then 'Y'
				Else 'N'
			End,																													-- 'Cancellation Indicator',
			Case
				When Ev.ConfirmedRTWDate Is Not Null And Not (TL.AdviceToPayServiceBenefitPercent = 100.00 And TL80.ClaimId Is Not Null) Then Replace (Convert(VarChar(10), Ev.ConfirmedRTWDate, 101),'/','')
				When NPP.ClaimId Is Not Null Then Replace (Convert(VarChar(10), Cast (NPP.NPPEndDate As Date), 101),'/','')
				When (C.AdminAreaCode = 'LTD' or IA.PolicyId In (910658,953338)) And CSM.Description like '%RTW%' Then Replace (Convert(VarChar(10), Cast (CS.ClaimStatusEffectiveDate As Date), 101),'/','')
				When IA.PolicyId = 910658 or IA.PolicyId = 953338 or C.AdminAreaCode = 'LTD' Then Replace (Convert(VarChar(10), DateAdd (mm,36,DateAdd (dd,1,CLI.LastWorkDate)), 101),'/','')
				When TL.ClaimId Is Not Null And DateAdd (dd,1,TL.EndDate) <= Cast (CT.DisabilityCertifyEndDate As Date) Then Replace (Convert(VarChar(10),DateAdd (dd,1,TL.EndDate), 101),'/','')
				When TL.ClaimId Is Not Null And DateAdd (dd,1,TL.EndDate) > Cast (CT.DisabilityCertifyEndDate As Date) Then Replace (Convert(VarChar(10),DateAdd (dd,1,CT.DisabilityCertifyEndDate), 101),'/','')
				When IA.PolicyId = 910658 And IP.EligibilityGroupLabelCode = '005' Then Replace (Convert(VarChar(10), DateAdd (dd,1,CT.DisabilityCertifyEndDate), 101),'/','')
				When IA.PolicyId = 630155 And IP.EligibilityGroupLabelCode = '100' Then Replace (Convert(VarChar(10), DateAdd (dd,1,CT.DisabilityCertifyEndDate), 101),'/','')
				Else Replace (Convert(VarChar(10), IsNull (DateAdd (dd,7,CLI.DisabilityBeginDate), DateAdd (dd,8,CLI.LastWorkDate)), 101),'/','')
			End,																													-- 'Action/Reason Effective Date',
			IsNull (Ev.EventID,C.ClaimId),																							-- 'Case Number',
			Null,																													-- 'Category Minor',
			Null,																													-- 'Original Start Date',
			Case
				When C.AdminAreaCode In ('STD','SIS') And TCSDemo.WorkStateProvince In ('CA', 'NJ', 'HI', 'RI') Then TCSDemo.WorkStateProvince 
			End,																													-- ' Work State'
			Replace (ME.SSN,'-',''),
			'C',
			Case
				When CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode = 'MUERR' Then 'MUERR'
				When ClaimStatusEventCode = 'CL' And ClaimStatusTypeCode = 'DENIAL' And ClaimStatusReasonCode = '191' Then 'MUERR'
			End,
			Case
				When	IA.PolicyId = 910658
					or	IA.PolicyId = 953338
					or	C.AdminAreaCode = 'LTD' Then Null
				When CT.DisabilityCertifyEndDate Is Null Then 1
			End,																													-- Calculated Expected RTW
			Case
				When NPP.ClaimId Is Not Null Then Replace (Convert(VarChar(10), Cast (NPP.NPPEndDate As Date), 101),'/','')
				When IA.PolicyId = 910658 or IA.PolicyId = 953338 or C.AdminAreaCode = 'LTD' Then Replace (Convert(VarChar(10), DateAdd (mm,36,DateAdd (dd,1,CLI.LastWorkDate)), 101),'/','')
				When TL.ClaimId Is Not Null And DateAdd (dd,1,TL.EndDate) <= Cast (CT.DisabilityCertifyEndDate As Date) Then Replace (Convert(VarChar(10),DateAdd (dd,1,TL.EndDate), 101),'/','')
				When TL.ClaimId Is Not Null And DateAdd (dd,1,TL.EndDate) > Cast (CT.DisabilityCertifyEndDate As Date) Then Replace (Convert(VarChar(10),DateAdd (dd,1,CT.DisabilityCertifyEndDate), 101),'/','')
				When IA.PolicyId = 910658 And IP.EligibilityGroupLabelCode = '005' Then Replace (Convert(VarChar(10), DateAdd (dd,1,CT.DisabilityCertifyEndDate), 101),'/','')
				When IA.PolicyId = 630155 And IP.EligibilityGroupLabelCode = '100' Then Replace (Convert(VarChar(10), DateAdd (dd,1,CT.DisabilityCertifyEndDate), 101),'/','')
				Else Replace (Convert(VarChar(10), IsNull (DateAdd (dd,7,CLI.DisabilityBeginDate), DateAdd (dd,8,CLI.LastWorkDate)), 101),'/','')
			End,																													-- 'Action/Reason Effective Date',
			@varLogMsg
		From DataIOClaim C
		Inner Join DataIOClaimantInfo CLI
			On	CLI.SubscriberID = C.SubscriberID
			And CLI.ClaimID = C.ClaimID
			And CLI.mapJobID = C.mapJobID
		Left Join #TmpCertThrough CT
			On CT.ClaimId = C.ClaimId
		Inner Join DataIOMember ME
			On	C.SubscriberID = ME.SubscriberID
			And C.mapJobID = ME.mapJobID
		Left Join DataIOTCSDemo TCSDemo
			On	TCSDemo.mapJobID = ME.mapJobId
			And	TCSDemo.EmployeeTaxpayerID = Replace (ME.SSN,'-','')
		Left Outer Join DataIOClaimStatus CS
			On	CS.ClaimId = C.ClaimId
			And	CS.mapJobId = C.mapJobID
			And Cast (CS.BeginRowDate As Date)<= @dRunDate
			And Cast (CS.EndRowDate As Date)>= @dRunDate
			And CS.BeginRowDate = (Select Max (CS2.BeginRowDate)
								From DataIOClaimStatus CS2
								Where	CS2.ClaimId = C.ClaimId
									And	CS2.mapJobId = C.mapJobID
									And Cast (CS2.BeginRowDate As Date)<= @dRunDate
									And Cast (CS2.EndRowDate As Date)>= @dRunDate)
		Left Join DataIOInsuredClaimInfo ICI
			On	ICI.mapJobID = C.mapJobID
			And ICI.ClaimID = C.ClaimID
		Inner Join DataIOIndividualAgreement IA
			On	IA.mapJobId = C.mapJobId
			And IA.ClaimId = C.ClaimId
		Inner Join #TmpRTWDates Ev
			On Ev.ClaimId = C.ClaimId
		Left Join DataIOFMLLEave Lv
			On	Lv.mapJobId = C.mapJobId
			And	Lv.EventID = Ev.EventId
		Left Outer Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = C.mapJobId
			And CL.ClassificationID = Lv.ClassificationID
		Left Join #TierList TL
			On TL.ClaimId = C.ClaimId
			And CT.DisabilityCertifyEndDate >= TL.BeginDate
		Left Join #TierList TL80
			On TL80.ClaimId = C.ClaimId
			And CT.DisabilityCertifyEndDate >= TL80.BeginDate
			And TL80.AdviceToPayServiceBenefitPercent = 80.00 
		Left Join DataIOIndividualPlan IP
			On IP.mapJobID = C.mapJobID
			And IP.ClaimID = C.ClaimID
		Inner Join carOCIClaimStatusMapping CSM
			On		CSM.Typecode = CS.ClaimStatusTypeCode
			And ReasonCode = CS.ClaimStatusReasonCode
		Inner Join #TmpNpp NPP
			On NPP.ClaimId = C.ClaimId
		Where C.mapJobId = @intJobID
			And Case
					When NPP.ClaimId Is Not Null Then NPP.NPPEndDate
					When Ev.ConfirmedRTWDate Is Not Null Then Ev.ConfirmedRTWDate
					When (C.AdminAreaCode = 'LTD' or IA.PolicyId In (910658,953338)) And CSM.Description like '%RTW%' Then CS.ClaimStatusEffectiveDate
					When IA.PolicyId = 910658 or IA.PolicyId = 953338 or C.AdminAreaCode = 'LTD' Then DateAdd (mm,36,DateAdd (dd,1,CLI.LastWorkDate))
					When TL.ClaimId Is Not Null And DateAdd (dd,1,TL.EndDate) <= Cast (CT.DisabilityCertifyEndDate As Date) Then DateAdd (dd,1,TL.EndDate)
					When TL.ClaimId Is Not Null And DateAdd (dd,1,TL.EndDate) > Cast (CT.DisabilityCertifyEndDate As Date) Then DateAdd (dd,1,CT.DisabilityCertifyEndDate)
					When IA.PolicyId = 910658 And IP.EligibilityGroupLabelCode = '005' Then IsNull (DateAdd (dd,14,CLI.DisabilityBeginDate), DateAdd (dd,15,CLI.LastWorkDate))
					When IA.PolicyId = 630155 And IP.EligibilityGroupLabelCode = '100' Then IsNull (DateAdd (dd,14,CLI.DisabilityBeginDate), DateAdd (dd,15,CLI.LastWorkDate))
					Else IsNull (DateAdd (dd,7,CLI.DisabilityBeginDate), DateAdd (dd,8,CLI.LastWorkDate))
				End <= @dRunDate
			And	Case
					When (IA.PolicyId = 910658 And IP.EligibilityGroupLabelCode = '005') or IA.PolicyId = 910658 or IA.PolicyId = 953338 or C.AdminAreaCode = 'LTD' Then Replace (Convert(VarChar(10), DateAdd (mm,36,DateAdd (dd,1,NPP.NPPEndDate)), 101),'/','')
					Else Replace (Convert(VarChar(10), IsNull (DateAdd (dd,1,CT.DisabilityCertifyEndDate),DateAdd (dd,@AddDaysForERTWCalc,IsNull (CLI.DisabilityBeginDate, DateAdd (dd,1,CLI.LastWorkDate)))), 101),'/','')
				End Is Not Null
			And Case 
				When TL.AdviceToPayServiceBenefitPercent = 100.00 And TL80.ClaimId Is Not Null Then Null
				When Ev.ConfirmedRTWDate Is Not Null Then Replace (Convert(VarChar(10), Ev.ConfirmedRTWDate, 101),'/','')
				When (C.AdminAreaCode = 'LTD' or IA.PolicyId In (910658,953338)) And CSM.Description like '%RTW%' Then Replace (Convert(VarChar(10), Cast (CS.ClaimStatusEffectiveDate As Date), 101),'/','')
			End Is Not Null
			And Not (		(IA.PolicyId = 910658 or IA.PolicyId = 953338 or C.AdminAreaCode = 'LTD')
						And (CLI.PrimaryDiagnosisCode Between '290' And '315' or CLI.PrimaryDiagnosisCode Like 'F%')
						And Case 
							When Ev.ConfirmedRTWDate Is Not Null Then Replace (Convert(VarChar(10), Ev.ConfirmedRTWDate, 101),'/','')
							When CSM.Description like '%RTW%' Then Replace (Convert(VarChar(10), Cast (CS.ClaimStatusEffectiveDate As Date), 101),'/','')
						End Is Null)


		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
		
		/*************************************************************************
		Write Detail Records - Claim LOA UNX - NPP
		*************************************************************************/	
		Set @varLogMsg = 'Write Detail Records - Claim LOA UNX - NPP'

		Insert Into DataIOGenericFMLA (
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
			Field20,
			Field30,
			Field31,
			Field49)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DT',																													-- mapRecordType
			Null,																													-- mapActionCode
			Null,																													-- mapErrorCode
			C.ClaimId,																												-- KeyField1
			C.ClaimId,																												-- KeyField2
			C.ClaimId,																												-- KeyField3
			'D',																													-- Record Type',
			RTrim (IsNull (TCSDemo.EmployeeID,ICI.EmployeeID)),																		-- Employee ID',
			Rtrim (Rtrim (ME.NameLast) + ', ' + Rtrim (ME.NameFirst) + ' ' + Left (ME.NameMiddle,1)),								-- Employee Name',
			'000000000',																											-- Social Security Number',

			Replace (Convert(VarChar(10), IsNull (CLI.DisabilityBeginDate, DateAdd (dd,1,CLI.LastWorkDate)), 101),'/',''),			-- 'Original Leave Start Date',
			'LOA',																													-- 'Action Code',
			'UNX',																													-- 'Action Reason Code',
			Case
				When	IA.PolicyId = 910658
					or	IA.PolicyId = 953338
					or	C.AdminAreaCode = 'LTD' Then Replace (Convert(VarChar(10), DateAdd (mm,36,DateAdd (dd,1,CLI.LastWorkDate)), 101),'/','')
				Else Replace (Convert(VarChar(10), IsNull (DateAdd (dd,1,CT.DisabilityCertifyEndDate),DateAdd (dd,@AddDaysForERTWCalc,IsNull (CLI.DisabilityBeginDate, DateAdd (dd,1,CLI.LastWorkDate)))), 101),'/','')
			End,																													-- 'Expected Return to Work Date',
			Null,																													-- 'Actual Return to Work Date',
			'N',																													-- Correction Indicator',
			Case
				When CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode = 'MUERR' Then 'Y'
				When ClaimStatusEventCode = 'CL' And ClaimStatusTypeCode = 'DENIAL' And ClaimStatusReasonCode = '191' Then 'Y'
				Else 'N'
			End,																													-- 'Cancellation Indicator',
			Replace (Convert(VarChar(10), NPP.NPPBEginDate, 101),'/',''),															-- 'Action/Reason Effective Date',
			IsNull (Ev.EventID,C.ClaimId),																							-- 'Case Number',
			Null,																													-- 'Category Minor',
			Null,																													-- 'Original Start Date',
			Case
				When C.AdminAreaCode In ('STD','SIS') And TCSDemo.WorkStateProvince In ('CA', 'NJ', 'HI', 'RI') Then TCSDemo.WorkStateProvince 
			End,																													-- ' Work State'
			Replace (ME.SSN,'-',''),
			'C',
			Case
				When CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode = 'MUERR' Then 'MUERR'
				When ClaimStatusEventCode = 'CL' And ClaimStatusTypeCode = 'DENIAL' And ClaimStatusReasonCode = '191' Then 'MUERR'
			End,
			Case
				When	IA.PolicyId = 910658
					or	IA.PolicyId = 953338
					or	C.AdminAreaCode = 'LTD' Then Null
				When CT.DisabilityCertifyEndDate Is Null Then 1
			End,																													-- Calculated Expected RTW
			@varLogMsg
		From DataIOClaim C
		Inner Join #TmpNpp NPP
			On NPP.ClaimId = C.ClaimId
		Inner Join DataIOClaimantInfo CLI
			On	CLI.SubscriberID = C.SubscriberID
			And CLI.ClaimID = C.ClaimID
			And CLI.mapJobID = C.mapJobID
		Inner Join DataIOMember ME
			On	C.SubscriberID = ME.SubscriberID
			And C.mapJobID = ME.mapJobID
		Left Join DataIOTCSDemo TCSDemo
			On	TCSDemo.mapJobID = ME.mapJobId
			And	TCSDemo.EmployeeTaxpayerID = Replace (ME.SSN,'-','')
		Left Outer Join DataIOClaimStatus CS
			On	CS.ClaimId = C.ClaimId
			And	CS.mapJobId = C.mapJobID
			And Cast (CS.BeginRowDate As Date)<= @dRunDate
			And Cast (CS.EndRowDate As Date)>= @dRunDate
			And CS.BeginRowDate = (Select Max (CS2.BeginRowDate)
								From DataIOClaimStatus CS2
								Where	CS2.ClaimId = C.ClaimId
									And	CS2.mapJobId = C.mapJobID
									And Cast (CS2.BeginRowDate As Date)<= @dRunDate
									And Cast (CS2.EndRowDate As Date)>= @dRunDate)
		Left Join DataIOInsuredClaimInfo ICI
			On	ICI.mapJobID = C.mapJobID
			And ICI.ClaimID = C.ClaimID
		Inner Join DataIOIndividualAgreement IA
			On	IA.mapJobId = C.mapJobId
			And IA.ClaimId = C.ClaimId
		Left Join #TmpCertThrough CT
			On CT.ClaimId = C.ClaimId
		Inner Join #TmpRTWDates Ev
			On Ev.ClaimId = C.ClaimId
		Where C.mapJobId = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Write Detail Records - Claim RFL UNX - NPP
		*************************************************************************/	
		Set @varLogMsg = 'Write Detail Records - Claim RFL UNX - NPP'

		Insert Into DataIOGenericFMLA (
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
			Field20,
			Field30,
			Field31,
			Field49)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DT',																													-- mapRecordType
			Null,																													-- mapActionCode
			Null,																													-- mapErrorCode
			C.ClaimId,																												-- KeyField1
			C.ClaimId,																												-- KeyField2
			C.ClaimId,																												-- KeyField3
			'D',																													-- Record Type',
			RTrim (IsNull (TCSDemo.EmployeeID,ICI.EmployeeID)),																		-- Employee ID',
			Rtrim (Rtrim (ME.NameLast) + ', ' + Rtrim (ME.NameFirst) + ' ' + Left (ME.NameMiddle,1)),								-- Employee Name',
			'000000000',																											-- Social Security Number',
			Replace (Convert(VarChar(10), IsNull (CLI.DisabilityBeginDate, DateAdd (dd,1,CLI.LastWorkDate)), 101),'/',''),			-- 'Original Leave Start Date',
			'RFL',																													-- 'Action Code',
			'UNX',																													-- 'Action Reason Code',
			Case
				When	IA.PolicyId = 910658
					or	IA.PolicyId = 953338
					or	C.AdminAreaCode = 'LTD' Then Replace (Convert(VarChar(10), DateAdd (mm,36,DateAdd (dd,1,CLI.LastWorkDate)), 101),'/','')
				Else Replace (Convert(VarChar(10), IsNull (DateAdd (dd,1,CT.DisabilityCertifyEndDate),DateAdd (dd,@AddDaysForERTWCalc,IsNull (CLI.DisabilityBeginDate, DateAdd (dd,1,CLI.LastWorkDate)))), 101),'/','')
			End,																													-- 'Expected Return to Work Date',
			Null,																													-- 'Actual Return to Work Date',
			'N',																													-- Correction Indicator',
			Case
				When CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode = 'MUERR' Then 'Y'
				When ClaimStatusEventCode = 'CL' And ClaimStatusTypeCode = 'DENIAL' And ClaimStatusReasonCode = '191' Then 'Y'
				Else 'N'
			End,																													-- 'Cancellation Indicator',
			Replace (Convert(VarChar(10), DateAdd (dd,1,NPP.NPPEndDate), 101),'/',''),												-- 'Action/Reason Effective Date',
			IsNull (Ev.EventID,C.ClaimId),																							-- 'Case Number',
			Null,																													-- 'Category Minor',
			Null,																													-- 'Original Start Date',
			Case
				When C.AdminAreaCode In ('STD','SIS') And TCSDemo.WorkStateProvince In ('CA', 'NJ', 'HI', 'RI') Then TCSDemo.WorkStateProvince 
			End,																													-- ' Work State'
			Replace (ME.SSN,'-',''),
			'C',
			Case
				When CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode = 'MUERR' Then 'MUERR'
				When ClaimStatusEventCode = 'CL' And ClaimStatusTypeCode = 'DENIAL' And ClaimStatusReasonCode = '191' Then 'MUERR'
			End,
			Case
				When	IA.PolicyId = 910658
					or	IA.PolicyId = 953338
					or	C.AdminAreaCode = 'LTD' Then Null
				When CT.DisabilityCertifyEndDate Is Null Then 1
			End,																													-- Calculated Expected RTW
			@varLogMsg
		From DataIOClaim C
		Inner Join #TmpNpp NPP
			On NPP.ClaimId = C.ClaimId
		Inner Join DataIOClaimantInfo CLI
			On	CLI.SubscriberID = C.SubscriberID
			And CLI.ClaimID = C.ClaimID
			And CLI.mapJobID = C.mapJobID
		Inner Join DataIOMember ME
			On	C.SubscriberID = ME.SubscriberID
			And C.mapJobID = ME.mapJobID
		Left Join DataIOTCSDemo TCSDemo
			On	TCSDemo.mapJobID = ME.mapJobId
			And	TCSDemo.EmployeeTaxpayerID = Replace (ME.SSN,'-','')
		Left Outer Join DataIOClaimStatus CS
			On	CS.ClaimId = C.ClaimId
			And	CS.mapJobId = C.mapJobID
			And Cast (CS.BeginRowDate As Date)<= @dRunDate
			And Cast (CS.EndRowDate As Date)>= @dRunDate
			And CS.BeginRowDate = (Select Max (CS2.BeginRowDate)
								From DataIOClaimStatus CS2
								Where	CS2.ClaimId = C.ClaimId
									And	CS2.mapJobId = C.mapJobID
									And Cast (CS2.BeginRowDate As Date)<= @dRunDate
									And Cast (CS2.EndRowDate As Date)>= @dRunDate)
		Left Join DataIOInsuredClaimInfo ICI
			On	ICI.mapJobID = C.mapJobID
			And ICI.ClaimID = C.ClaimID
		Inner Join DataIOIndividualAgreement IA
			On	IA.mapJobId = C.mapJobId
			And IA.ClaimId = C.ClaimId
		Left Join #TmpCertThrough CT
			On CT.ClaimId = C.ClaimId
		Inner Join #TmpRTWDates Ev
			On Ev.ClaimId = C.ClaimId
		Left Join DataIOGenericfmla D
			On	D.mapJobId=  C.mapJobId
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.KeyField1 = C.ClaimId
			And D.Field6 = 'RFL'
			And D.Field7 = 'UNX'
		Where C.mapJobId = @intJobID
			And D.KeyField1 Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Write Detail Records - Claims M&N RFL LIS
		*************************************************************************/	
		Set @varLogMsg = 'Write Detail Records - Claims M&N RFL LIS'

		Insert Into DataIOGenericFMLA (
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
			Field20,
			Field30,
			Field49)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DT',																													-- mapRecordType
			Null,																													-- mapActionCode
			Null,																													-- mapErrorCode
			C.ClaimId,																												-- KeyField1
			'RFL',																													-- KeyField2
			C.ClaimId,																												-- KeyField3
			'D',																													-- Record Type',
			RTrim (IsNull (TCSDemo.EmployeeID,ICI.EmployeeID)),																		-- Employee ID',
			Rtrim (Rtrim (ME.NameLast) + ', ' + Rtrim (ME.NameFirst) + ' ' + Left (ME.NameMiddle,1)),								-- Employee Name',
			'000000000',																											-- Social Security Number',
			Replace (Convert(VarChar(10), IsNull (CLI.DisabilityBeginDate, DateAdd (dd,1,CLI.LastWorkDate)), 101),'/',''),			-- 'Original Leave Start Date',
			'RFL',																													-- 'Action Code',
			Case
				When IA.PolicyId = 910658 And IP.EligibilityGroupLabelCode = '005' Then 'LTA'
				When IA.PolicyId = 910658 Then 'LIS'
				When IA.PolicyId = 953338 Then 'LIS'
				When C.AdminAreaCode = 'LTD' Then 'LIS'
				Else 'LIS'
			End,																													-- 'Action Reason Code',
			Replace (Convert(VarChar(10), DateAdd (mm,36,DateAdd (dd,1,CLI.LastWorkDate)), 101),'/',''),							-- 'Expected Return to Work Date',
			Null,																													-- 'Actual Return to Work Date',
			'N',																													-- Correction Indicator',
			Case
				When CSM.TypeCode = 'Denial' Then 'Y' 
				When CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode = 'MUERR' Then 'Y'
				When ClaimStatusEventCode = 'CL' And ClaimStatusTypeCode = 'DENIAL' And ClaimStatusReasonCode = '191' Then 'Y'
				Else 'N'
			End,																													-- 'Cancellation Indicator',
			Replace (Convert(VarChar(10), DateAdd (mm,24,DateAdd(d, 1, IsNull (LCC.UserEliminationPeriodEndDate,LCC.PlanEliminationPeriodEndDate))), 101),'/',''),	-- 'Action/Reason Effective Date',
			IsNull (Ev.EventID,C.ClaimId),																							-- 'Case Number',
			Null,																													-- 'Category Minor',
			Null,																													-- 'Original Start Date',
			Null,																													-- ' Work State'
			Replace (ME.SSN,'-',''),
			'C',
			Case
				When CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode = 'MUERR' Then 'MUERR'
				When ClaimStatusEventCode = 'CL' And ClaimStatusTypeCode = 'DENIAL' And ClaimStatusReasonCode = '191' Then 'MUERR'
			End,
			@varLogMsg
		From DataIOClaim C
		Inner Join DataIOClaimantInfo CLI
			On	CLI.SubscriberID = C.SubscriberID
			And CLI.ClaimID = C.ClaimID
			And CLI.mapJobID = C.mapJobID
		Inner Join DataIOLTDClaimCoverage LCC
			On	LCC.mapJobId = C.mapJobId
			And LCC.ClaimId = C.ClaimId
		Inner Join DataIOMember ME
			On	C.SubscriberID = ME.SubscriberID
			And C.mapJobID = ME.mapJobID
		Left Join DataIOTCSDemo TCSDemo
			On	TCSDemo.mapJobID = ME.mapJobId
			And	TCSDemo.EmployeeTaxpayerID = Replace (ME.SSN,'-','')
		Left Outer Join DataIOClaimStatus CS
			On	CS.ClaimId = C.ClaimId
			And	CS.mapJobId = C.mapJobID
			And Cast (CS.BeginRowDate As Date)<= @dRunDate
			And Cast (CS.EndRowDate As Date)>= @dRunDate
			And CS.BeginRowDate = (Select Max (CS2.BeginRowDate)
								From DataIOClaimStatus CS2
								Where	CS2.ClaimId = C.ClaimId
									And	CS2.mapJobId = C.mapJobID
									And Cast (CS2.BeginRowDate As Date)<= @dRunDate
									And Cast (CS2.EndRowDate As Date)>= @dRunDate)
		Left Join DataIOInsuredClaimInfo ICI
			On	ICI.mapJobID = C.mapJobID
			And ICI.ClaimID = C.ClaimID
		Inner Join DataIOIndividualAgreement IA
			On	IA.mapJobId = C.mapJobId
			And IA.ClaimId = C.ClaimId
		Inner Join #TmpRTWDates Ev
			On Ev.ClaimId = C.ClaimId
		Left Join DataIOIndividualPlan IP
			On IP.mapJobID = C.mapJobID
			And IP.ClaimID = C.ClaimID
		Inner Join carOCIClaimStatusMapping CSM
			On		CSM.Typecode = CS.ClaimStatusTypeCode
			And ReasonCode = CS.ClaimStatusReasonCode
		Where C.mapJobId = @intJobID
			And CLI.LastWorkDate Is Not Null
			And (IA.PolicyId = 910658 or IA.PolicyId = 953338 or C.AdminAreaCode = 'LTD')
			And (CLI.PrimaryDiagnosisCode Between '290' And '315' or CLI.PrimaryDiagnosisCode Like 'F%')
			And Case 
				When Ev.ConfirmedRTWDate Is Not Null Then Replace (Convert(VarChar(10), Ev.ConfirmedRTWDate, 101),'/','')
				When CSM.Description like '%RTW%' Then Replace (Convert(VarChar(10), Cast (CS.ClaimStatusEffectiveDate As Date), 101),'/','')
				When (C.AdminAreaCode = 'LTD' or IA.PolicyId In (910658,953338)) And CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode = 'TERM' Then Replace (Convert(VarChar(10), Cast (CS.ClaimStatusEffectiveDate As Date), 101),'/','')
			End Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Write Detail Records - Claims M&N LOA UML
		*************************************************************************/	
		Set @varLogMsg = 'Write Detail Records - Claims M&N LOA UML'

		Insert Into DataIOGenericFMLA (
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
			Field20,
			Field30,
			Field49)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DT',																													-- mapRecordType
			Null,																													-- mapActionCode
			Null,																													-- mapErrorCode
			C.ClaimId,																												-- KeyField1
			C.ClaimId,																												-- KeyField1
			C.ClaimId,																												-- KeyField3
			'D',																													-- Record Type',
			RTrim (IsNull (TCSDemo.EmployeeID,ICI.EmployeeID)),																		-- Employee ID',
			Rtrim (Rtrim (ME.NameLast) + ', ' + Rtrim (ME.NameFirst) + ' ' + Left (ME.NameMiddle,1)),								-- Employee Name',
			'000000000',																											-- Social Security Number',
			Replace (Convert(VarChar(10), IsNull (CLI.DisabilityBeginDate, DateAdd (dd,1,CLI.LastWorkDate)), 101),'/',''),			-- 'Original Leave Start Date',
			'LOA',																													-- 'Action Code',
			'UML',																													-- 'Action Reason Code',
			Replace (Convert(VarChar(10), DateAdd (mm,36,DateAdd (dd,1,CLI.LastWorkDate)), 101),'/',''),							-- 'Expected Return to Work Date',
			Null,																													-- 'Actual Return to Work Date',
			'N',																													-- Correction Indicator',
			Case
				When CSM.TypeCode = 'Denial' Then 'Y' 
				When CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode = 'MUERR' Then 'Y'
				When ClaimStatusEventCode = 'CL' And ClaimStatusTypeCode = 'DENIAL' And ClaimStatusReasonCode = '191' Then 'Y'
				Else 'N'
			End,																													-- 'Cancellation Indicator',
			Replace (Convert(VarChar(10), DateAdd (mm,24,DateAdd(d, 1, IsNull (LCC.UserEliminationPeriodEndDate,LCC.PlanEliminationPeriodEndDate))), 101),'/',''),	-- 'Action/Reason Effective Date',
			IsNull (Ev.EventID,C.ClaimId),																							-- 'Case Number',
			Null,																													-- 'Category Minor',
			Null,																													-- 'Original Start Date',
			Null,																													-- ' Work State'
			Replace (ME.SSN,'-',''),
			'C',
			Case
				When CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode = 'MUERR' Then 'MUERR'
				When ClaimStatusEventCode = 'CL' And ClaimStatusTypeCode = 'DENIAL' And ClaimStatusReasonCode = '191' Then 'MUERR'
			End,
			@varLogMsg
		From DataIOClaim C
		Inner Join DataIOClaimantInfo CLI
			On	CLI.SubscriberID = C.SubscriberID
			And CLI.ClaimID = C.ClaimID
			And CLI.mapJobID = C.mapJobID
		Inner Join DataIOLTDClaimCoverage LCC
			On	LCC.mapJobId = C.mapJobId
			And LCC.ClaimId = C.ClaimId
		Inner Join DataIOMember ME
			On	C.SubscriberID = ME.SubscriberID
			And C.mapJobID = ME.mapJobID
		Left Join DataIOTCSDemo TCSDemo
			On	TCSDemo.mapJobID = ME.mapJobId
			And	TCSDemo.EmployeeTaxpayerID = Replace (ME.SSN,'-','')
		Left Outer Join DataIOClaimStatus CS
			On	CS.ClaimId = C.ClaimId
			And	CS.mapJobId = C.mapJobID
			And Cast (CS.BeginRowDate As Date)<= @dRunDate
			And Cast (CS.EndRowDate As Date)>= @dRunDate
			And CS.BeginRowDate = (Select Max (CS2.BeginRowDate)
								From DataIOClaimStatus CS2
								Where	CS2.ClaimId = C.ClaimId
									And	CS2.mapJobId = C.mapJobID
									And Cast (CS2.BeginRowDate As Date)<= @dRunDate
									And Cast (CS2.EndRowDate As Date)>= @dRunDate)
		Left Join DataIOInsuredClaimInfo ICI
			On	ICI.mapJobID = C.mapJobID
			And ICI.ClaimID = C.ClaimID
		Inner Join DataIOIndividualAgreement IA
			On	IA.mapJobId = C.mapJobId
			And IA.ClaimId = C.ClaimId
		Inner Join #TmpRTWDates Ev
			On Ev.ClaimId = C.ClaimId
		Left Join DataIOIndividualPlan IP
			On IP.mapJobID = C.mapJobID
			And IP.ClaimID = C.ClaimID
		Inner Join carOCIClaimStatusMapping CSM
			On		CSM.Typecode = CS.ClaimStatusTypeCode
			And ReasonCode = CS.ClaimStatusReasonCode
		Where C.mapJobId = @intJobID
			And CLI.LastWorkDate Is Not Null
			And (IA.PolicyId = 910658 or IA.PolicyId = 953338 or C.AdminAreaCode = 'LTD')
			And (CLI.PrimaryDiagnosisCode Between '290' And '315' or CLI.PrimaryDiagnosisCode Like 'F%')
			And Case 
					When Ev.ConfirmedRTWDate Is Not Null Then Replace (Convert(VarChar(10), Ev.ConfirmedRTWDate, 101),'/','')
					When CSM.Description like '%RTW%' Then Replace (Convert(VarChar(10), Cast (CS.ClaimStatusEffectiveDate As Date), 101),'/','')
				End Is Null
		
		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Write Detail Records - Claims M&N RFL UML
		*************************************************************************/	
		Set @varLogMsg = 'Write Detail Records - Claims M&N RFL UML'

		Insert Into DataIOGenericFMLA (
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
			Field20,
			Field30,
			Field49)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DT',																													-- mapRecordType
			Null,																													-- mapActionCode
			Null,																													-- mapErrorCode
			C.ClaimId,																												-- KeyField1
			'RFL',																													-- KeyField2
			C.ClaimId,																												-- KeyField3
			'D',																													-- Record Type',
			RTrim (IsNull (TCSDemo.EmployeeID,ICI.EmployeeID)),																		-- Employee ID',
			Rtrim (Rtrim (ME.NameLast) + ', ' + Rtrim (ME.NameFirst) + ' ' + Left (ME.NameMiddle,1)),								-- Employee Name',
			'000000000',																											-- Social Security Number',
			Replace (Convert(VarChar(10), IsNull (CLI.DisabilityBeginDate, DateAdd (dd,1,CLI.LastWorkDate)), 101),'/',''),			-- 'Original Leave Start Date',
			'RFL',																													-- 'Action Code',
			'UML',																													-- 'Action Reason Code',
			Replace (Convert(VarChar(10), DateAdd (mm,36,DateAdd (dd,1,CLI.LastWorkDate)), 101),'/',''),							-- 'Expected Return to Work Date',
			Null,																													-- 'Actual Return to Work Date',
			'N',																													-- Correction Indicator',
			Case
				When CSM.TypeCode = 'Denial' Then 'Y' 
				When CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode = 'MUERR' Then 'Y'
				When ClaimStatusEventCode = 'CL' And ClaimStatusTypeCode = 'DENIAL' And ClaimStatusReasonCode = '191' Then 'Y'
				Else 'N'
			End,																													-- 'Cancellation Indicator',
			Replace (Convert(VarChar(10), DateAdd (mm,36,DateAdd (dd,1,CLI.LastWorkDate)), 101),'/',''),							-- 'Action/Reason Effective Date',
			IsNull (Ev.EventID,C.ClaimId),																							-- 'Case Number',
			Null,																													-- 'Category Minor',
			Null,																													-- 'Original Start Date',
			Null,																													-- ' Work State'
			Replace (ME.SSN,'-',''),
			'C',
			Case
				When CS.ClaimStatusEventCode = 'CL' And CS.ClaimStatusTypeCode = 'MUERR' Then 'MUERR'
				When ClaimStatusEventCode = 'CL' And ClaimStatusTypeCode = 'DENIAL' And ClaimStatusReasonCode = '191' Then 'MUERR'
			End,
			@varLogMsg
		From DataIOClaim C
		Inner Join DataIOClaimantInfo CLI
			On	CLI.SubscriberID = C.SubscriberID
			And CLI.ClaimID = C.ClaimID
			And CLI.mapJobID = C.mapJobID
		Inner Join DataIOLTDClaimCoverage LCC
			On	LCC.mapJobId = C.mapJobId
			And LCC.ClaimId = C.ClaimId
		Inner Join DataIOMember ME
			On	C.SubscriberID = ME.SubscriberID
			And C.mapJobID = ME.mapJobID
		Left Join DataIOTCSDemo TCSDemo
			On	TCSDemo.mapJobID = ME.mapJobId
			And	TCSDemo.EmployeeTaxpayerID = Replace (ME.SSN,'-','')
		Left Outer Join DataIOClaimStatus CS
			On	CS.ClaimId = C.ClaimId
			And	CS.mapJobId = C.mapJobID
			And Cast (CS.BeginRowDate As Date)<= @dRunDate
			And Cast (CS.EndRowDate As Date)>= @dRunDate
			And CS.BeginRowDate = (Select Max (CS2.BeginRowDate)
								From DataIOClaimStatus CS2
								Where	CS2.ClaimId = C.ClaimId
									And	CS2.mapJobId = C.mapJobID
									And Cast (CS2.BeginRowDate As Date)<= @dRunDate
									And Cast (CS2.EndRowDate As Date)>= @dRunDate)
		Left Join DataIOInsuredClaimInfo ICI
			On	ICI.mapJobID = C.mapJobID
			And ICI.ClaimID = C.ClaimID
		Inner Join DataIOIndividualAgreement IA
			On	IA.mapJobId = C.mapJobId
			And IA.ClaimId = C.ClaimId
		Inner Join #TmpRTWDates Ev
			On Ev.ClaimId = C.ClaimId
		Left Join DataIOIndividualPlan IP
			On IP.mapJobID = C.mapJobID
			And IP.ClaimID = C.ClaimID
		Inner Join carOCIClaimStatusMapping CSM
			On		CSM.Typecode = CS.ClaimStatusTypeCode
			And ReasonCode = CS.ClaimStatusReasonCode
		Where C.mapJobId = @intJobID
			And CLI.LastWorkDate Is Not Null
			And (IA.PolicyId = 910658 or IA.PolicyId = 953338 or C.AdminAreaCode = 'LTD')
			And (CLI.PrimaryDiagnosisCode Between '290' And '315' or CLI.PrimaryDiagnosisCode Like 'F%')
			And Case 
					When Ev.ConfirmedRTWDate Is Not Null Then Replace (Convert(VarChar(10), Ev.ConfirmedRTWDate, 101),'/','')
					When CSM.Description like '%RTW%' Then Replace (Convert(VarChar(10), Cast (CS.ClaimStatusEffectiveDate As Date), 101),'/','')
				End Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Update Claim Key Fields
		*************************************************************************/	
		Set @varLogMsg = 'Update Claim Key Fields'

		Update D
			Set KeyField2 = Case When KeyField2 = 'RFLNPP' Then KeyField2 Else Field6 End,
				KeyField3 = Case
								When KeyField3 = 'NPP' Then Field7 + Field5
								Else Field7
							End
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And Field20 = 'C'
			And D.mapDirectionFlag = 0

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/*
		/*************************************************************************
		Restore Prior RTW Date if Removed
		*************************************************************************/	
		Set @varLogMsg = 'Restore Prior RTW Date if Removed'

		Update D
			Set D.Field9 = TLS.ActualReturnToWorkDate,
				D.Field12 = TLS.ActionReasonEffectiveDate,
				D.Field50 = IsNull (D.Field50,'') + '--' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join #tmpLAstSentRecords TLS
			On	TLS.Keyfield1 = D.KeyField1
			And	TLS.Keyfield2 = D.KeyField2
			And	TLS.Keyfield3 = D.KeyField3
			And TLS.ActualReturnToWorkDate Is Not NULL
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field20 = 'C'
			And D.KeyField2 = 'RFL'
			And D.Field9 Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Cancel UNX Rows if Prior RTW Date Restored
		*************************************************************************/	
		Set @varLogMsg = 'Cancel UNX Rows if Prior RTW Date Restored'

		Update D
			Set D.Field11 = 'Y',
				D.Field50 = IsNull (D.Field50,'') + '--' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join #TmpLastSentRecords TLS
			On	TLS.Keyfield1 = D.KeyField1
			And	TLS.Keyfield2 = 'RFL'
			And TLS.KeyField3 <> 'UNX'
			And TLS.ActualReturnToWorkDate Is Not NULL
			And TLS.CancellationIndicator = 'Y'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field20 = 'C'
			And D.KeyField3 = 'UNX'
			And D.Field11 = 'N'

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
*/
		/*************************************************************************
		Set Effective Date for LTD if Blank
		*************************************************************************/	
		Set @varLogMsg = 'Set Effective Date for LTD if Blank'

		Update D
			Set D.Field12 = H.ActionReasonEffectiveDate,
				D.Field50 = IsNull (D.Field50,'') + '--' + @varLogMsg + ' Last Sent'
		From DataIOGenericFMLA D
		Inner Join #TmpLastSentRecords H
			On	H.KeyField1 = D.KeyField1
			And	H.KeyField2 = D.KeyField2
			And	H.KeyField3 = D.KeyField3
		Where D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			and D.Field6 = 'LOA'
			And D.Field7 = 'LIS'
			And D.Field12 Is Null
					
		Update D
			Set D.Field12 = D2.Field12,
				D.Field50 = IsNull (D.Field50,'') + '--' + @varLogMsg + ' Last UNX'
		From DataIOGenericFMLA D
		Inner Join DataIOGenericFMLA D2
			On	D2.mapJobID = @intJobID
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
			And D2.Field17 = D.Field17
			And D2.KeyField1 <> D.KeyField1
			and D2.Field6 = 'LOA'
			And D2.Field7 = 'UNX'
			And ABS (DateDiff (day,Cast (Stuff (stuff(IsNull (D.Field5,'01013900'),3,0,'/'),6,0,'/') As Date),Cast (Stuff (stuff(IsNull (D2.Field5,'01013900'),3,0,'/'),6,0,'/') As Date))) < 7
		Where D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			and D.Field6 = 'LOA'
			And D.Field7 = 'LIS'
			And D.Field12 Is Null

		Update D
			Set D.Field12 = Replace (Convert(VarChar(10), IsNull (DateAdd (dd,7,CLI.DisabilityBeginDate), DateAdd (dd,8,CLI.LastWorkDate)), 101),'/',''),
				D.Field50 = IsNull (D.Field50,'') + '--' + @varLogMsg + ' Disability Begin Date'
		From DataIOGenericFMLA D
		Inner Join DataIOClaimantInfo CLI
			On	CLI.ClaimID = D.KeyField1
			And CLI.mapJobID = D.mapJobID
		Where D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			and D.Field6 = 'LOA'
			And D.Field7 = 'LIS'
			And D.Field12 Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
			
		/*************************************************************************
		Update Correction Sort Order Field
		*************************************************************************/	
		Set @varLogMsg = 'Update Correction Sort Order Field'

		Update D
			Set Field21 = 'N'
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
			
		/******************************************************************
		Build Linked Leaves
		*******************************************************************/
		Set @varLogMsg = 'Build Linked Leaves'

		Select Distinct 
			LL.ReedLeaveNumber,
			LL.EventId,
			Max (Cast (Stuff (stuff(D.Field8,3,0,'/'),6,0,'/') As Date)) As ExpectedRTWDate,
			Min (D.Field11) As Field11,
			0 CurrentRow
		Into #TmpLinkedLeaves
		From DataIOGenericFMLA D
		Inner Join CarAIGLinkedLeaves LL
			On	LL.EventId = D.Field13
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field20 = 'L'
			And D.Field7 <> 'MAT'
		Group By
			LL.ReedLeaveNumber,
			LL.EventId

		Update TL
			Set CurrentRow = 1
		From #TmpLinkedLeaves TL
		Inner Join #TmpLinkedLeaves TL2
			On	TL2.ReedLeaveNumber = TL.ReedLeaveNumber
			And TL2.EventId = TL.EventId
			And	TL2.ExpectedRTWDate = (Select Max (TL3.ExpectedRTWDate)
								  From #TmpLinkedLeaves TL3
									Where TL3.ReedLeaveNumber = TL.ReedLeaveNumber
										And TL3.Field11 = 'N')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Update Linked Leaves To Set End Dates
		*************************************************************************/	
		Set @varLogMsg = 'Update Linked Leaves To Set End Dates'

		Update D
			Set D.Field11 = 'Y',
				Field50 = IsNull (D.Field50,'') + '--' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join #TmpLinkedLeaves TL
			On	TL.EventId = D.Field13
			And	TL.CurrentRow = 0
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field20 = 'L'
			And D.Field7 <> 'MAT'

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
			
		/*************************************************************************
		Update Leave Reed Numbers
		*************************************************************************/	
		Set @varLogMsg = 'Update Leave Reed Numbers'

		Update D
			Set D.Field23 = LL.ReedLeaveNumber
		From DataIOGenericFMLA D
		Inner Join CarAIGLinkedLeaves LL
			On	LL.EventId = D.Field13
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Update Leave Reed Numbers - Claims
		*************************************************************************/	
		Set @varLogMsg = 'Update Leave Reed Numbers - Claims'

		Update D2
			Set Field23 = D.Field23
		From DataIOGenericFMLA D
		Inner Join DataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And D2.keyfield3 Not In ('LTA','LIS')
			And D2.Field2 = D.Field2
			And ABS (DateDiff (day,Stuff (Stuff(D.Field5,3,0,'/'),6,0,'/'),Stuff (Stuff(D2.Field5,3,0,'/'),6,0,'/'))) < 7
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
			And D2.Field20 = 'C'
			And D2.Field23 Is Null
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.KeyField3 <> 'WRC'
			And D.Field20 = 'L'
			And D.Field23 Is Not Null		

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/*
-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
		/*************************************************************************
		Build Leave Date Ranges WRC
		*************************************************************************/	
		Set @varLogMsg = 'Build Leave Date Ranges WRC'

		Select Distinct
			LS.Field2 As 'EmployeeID',
			LS.Keyfield1 As EventPeriod,
			Cast (Stuff (stuff(LS.Field12,3,0,'/'),6,0,'/') As Date) As StartDate,
			Cast (Stuff (stuff(LE.Field12,3,0,'/'),6,0,'/') As Date) As EndDate
		Into #TmpLeaveRangesWRC
		From DataIOGenericFMLA C
		Inner Join DataIOGenericFMLA LS
			On	LS.mapJobID = @intJobID
			And LS.mapRecordType = 'DT'
			And LS.mapDirectionFlag = 0
			And LS.Field11 = 'N'
			And LS.Field20 = 'L'
			And LS.Field2 = C.Field2
			And LS.KeyField2 In ('PLA','LOA')
			aND LS.KeyField3 = 'WRC'
		Inner Join DataIOGenericFMLA LE
			On	LE.mapJobID = @intJobID
			And LE.mapRecordType = 'DT'
			And LE.mapDirectionFlag = 0
			And LE.Field11 = 'N'
			And LE.Field20 = 'L'
			And LE.Field2 = C.Field2
			And LE.KeyField2 ='RFL'
			aND LE.KeyField3 = 'WRC'
		Where	C.mapJobID = @intJobID
			And C.mapRecordType = 'DT'
			And C.mapDirectionFlag = 0
			And C.Field11 = 'N'
			And C.Field20 = 'C'
			And IsNull (C.Field2,'') <> ''
			And LS.Field7 <> 'UNX'

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
		

		/*************************************************************************
		Build Claim Date Ranges WRC
		*************************************************************************/	
		Set @varLogMsg = 'Build Claim Date Ranges WRC'

		Select Distinct
			D.Field2 As 'EmployeeID',
			D.Keyfield1 As ClaimId,
			D.KeyField3,
			Min (Cast (Stuff (stuff(D.Field12,3,0,'/'),6,0,'/') As Date)) As StartDate,
			Max (Cast (Stuff (stuff(D.Field12,3,0,'/'),6,0,'/') As Date)) As EndDate
		Into #TmpClaimRangesWRC
		From DataIOGenericFMLA D
		Inner Join #TmpLeaveRangesWRC L
			On L.EmployeeID = D.Field2
		Where D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field11 = 'N'
			And D.Field20 = 'C'
			And IsNull (D.Field2,'') <> ''
		Group By
			D.Field2,
			D.Keyfield1,
			D.KeyField3

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
		
		/*************************************************************************
		Build Leave Overlapping Dates WRC
		*************************************************************************/	
		Set @varLogMsg = 'Build Leave Overlapping Dates WRC'

		Select
			CR.EmployeeID,
			CR.ClaimId,
			CR.KeyField3,
			Case
				When	CR.StartDate >= LRStart.StartDate
					And CR.EndDate <= LREnd.EndDate Then 'Y'
				Else 'N'
			End As Cancel,
			Case
				When	CR.StartDate < LREnd.EndDate
					And CR.EndDate > LREnd.EndDate Then  LREnd.EndDate
				Else CR.StartDate
			End As NewStartDate,
			Case
				When	CR.StartDate < LRStart.StartDate
					And CR.EndDate > LRStart.StartDate Then LRStart.StartDate
				Else CR.EndDate
			End As NewEndDate
		Into #TmpOverlappingWRC
		From #TmpClaimRangesWRC CR
		Inner Join #TmpLeaveRangesWRC LRStart
		On		LRStart.EmployeeID = CR.EmployeeID
			And	CR.StartDate < LRStart.EndDate
			And CR.EndDate > LRStart.StartDate
			And LRStart.StartDate = (Select Min (LRStart2.StartDate)
									From #TmpLeaveRangesWRC LRStart2
										Where	LRStart2.EmployeeID = CR.EmployeeID
											And	CR.StartDate <= LRStart2.EndDate
											And CR.EndDate >= LRStart2.StartDate)
		Inner Join #TmpLeaveRangesWRC LREnd
		On		LREnd.EmployeeID = CR.EmployeeID
			And	CR.StartDate < LREnd.EndDate
			And CR.EndDate > LREnd.StartDate
			And LREnd.EndDate = (Select Max (LREnd2.EndDate)
									From #TmpLeaveRangesWRC LREnd2
										Where	LREnd2.EmployeeID = CR.EmployeeID
											And	CR.StartDate <= LREnd2.EndDate
											And CR.EndDate >= LREnd2.StartDate)

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Update Overlapping Leaves WRC
		*************************************************************************/	
		Set @varLogMsg = 'Update Overlapping Leaves WRC'

		Update D
			Set Field11 = OL.Cancel,
				Field12 =	Case
								When D.Field6 <> 'RFL' And D.Field7 <> 'UNX' Then Replace (Convert(VarChar(10), OL.NewStartDate, 101),'/','')
								When D.Field6 = 'RFL' And D.Field7 = 'UNX' Then D.Field12
								When OL.NewStartDate <= OL.NewEndDate Then Replace (Convert(VarChar(10), OL.NewEndDate, 101),'/','')
								Else D.Field12
							End,
				Field61 =	Case
								When D.Field6 <> 'RFL' And D.Field7 <> 'UNX' Then Replace (Convert(VarChar(10), OL.NewStartDate, 101),'/','')
								When D.Field6 = 'RFL' And D.Field7 = 'UNX' Then D.Field12
								Else Replace (Convert(VarChar(10), OL.NewEndDate, 101),'/','')
							End,
				Field50 = IsNull (D.Field50,'') + '--' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join #TmpOverlappingWRC OL
			On	OL.ClaimId = D.KeyField1
			And	OL.KeyField3 = D.KeyField3
		Where D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field11 = 'N'
--and 2 = 1

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
*/
		/*************************************************************************
		Build Claim Date Ranges
		*************************************************************************/	
		Set @varLogMsg = 'Build Claim Date Ranges'

		Select
			D.Field2 As 'EmployeeID',
			D.Keyfield1 As ClaimId,
			Min (Cast (Stuff (stuff(D.Field12,3,0,'/'),6,0,'/') As Date)) As StartDate,
			Max (Cast (Stuff (stuff(D.Field12,3,0,'/'),6,0,'/') As Date)) As EndDate
		Into #TmpClaimRanges
		From DataIOGenericFMLA D
		Where D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field11 = 'N'
			And D.Field20 = 'C'
			And IsNull (D.Field2,'') <> ''
			And D.Field7 <> 'UNX'
		Group By
			D.Field2,
			D.Keyfield1

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
			
		/*************************************************************************
		Build Leave Date Ranges
		*************************************************************************/	
		Set @varLogMsg = 'Build Leave Date Ranges'

		Select
			D.Field2 As 'EmployeeID',
			D.Keyfield1 As EventPeriod,
			Min (Cast (Stuff (stuff(D.Field12,3,0,'/'),6,0,'/') As Date)) As StartDate,
			Max (Cast (Stuff (stuff(D.Field12,3,0,'/'),6,0,'/') As Date)) As EndDate
		Into #TmpLeaveRanges
		From DataIOGenericFMLA D
		Where D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field11 = 'N'
			And D.Field20 = 'L'
			And IsNull (D.Field2,'') <> ''
			And (   D.Field7 <> 'UNX'
				 or Not Exists (Select *
								From DataIOGenericFMLA D2
								Where D2.mapJobID = @intJobID
									And D2.mapRecordType = 'DT'
									And D2.mapDirectionFlag = 0
									And D2.Field11 = 'N'
									And D2.Field20 = 'L'
									And IsNull (D2.Field2,'') <> ''
									And D2.Field7 <> 'UNX'
									And D2.KeyField1 = D.KeyField1))
			And D.Field7 <> 'WRC'
			And D.KeyField3 = Left (D.KeyField3,3)

		Group By
			D.Field2,
			D.Keyfield1

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
		
		/*************************************************************************
		Build Leave Overlapping Dates
		*************************************************************************/	
		Set @varLogMsg = 'Build Leave Overlapping Dates'

		Select
			LR.EmployeeID,
			LR.EventPeriod,
			Case
				When	LR.StartDate >= CRStart.StartDate
					And LR.EndDate <= CREnd.EndDate Then 'Y'
				Else 'N'
			End As Cancel,
			Case
				When	LR.StartDate < CREnd.EndDate
					And LR.EndDate > CREnd.EndDate Then  CREnd.EndDate
				Else LR.StartDate
			End As NewStartDate,
			Case
				When	LR.StartDate < CRStart.StartDate
					And LR.EndDate > CRStart.StartDate Then CRStart.StartDate
				Else LR.EndDate
			End As NewEndDate
		Into #TmpOverlapping
		From #TmpLeaveRanges LR
		Inner Join #TmpClaimRanges CRStart
		On		CRStart.EmployeeID = LR.EmployeeID
			And	LR.StartDate <= CRStart.EndDate
			And LR.EndDate >= CRStart.StartDate
			And CRStart.StartDate = (Select Min (CRStart2.StartDate)
									From #TmpClaimRanges CRStart2
										Where	CRStart2.EmployeeID = LR.EmployeeID
											And	LR.StartDate <= CRStart2.EndDate
											And LR.EndDate >= CRStart2.StartDate)
		Inner Join #TmpClaimRanges CREnd
		On		CREnd.EmployeeID = LR.EmployeeID
			And	LR.StartDate <= CREnd.EndDate
			And LR.EndDate >= CREnd.StartDate
			And CREnd.EndDate = (Select Max (CREnd2.EndDate)
									From #TmpClaimRanges CREnd2
										Where	CREnd2.EmployeeID = LR.EmployeeID
											And	LR.StartDate <= CREnd2.EndDate
											And LR.EndDate >= CREnd2.StartDate)

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
			
		/*************************************************************************
		Update Overlapping Leaves
		*************************************************************************/	
		Set @varLogMsg = 'Update Overlapping Leaves'

		Update D
			Set Field11 = OL.Cancel,
				Field12 =	Case
								When D.Field6 <> 'RFL' And D.Field7 <> 'UNX' Then Replace (Convert(VarChar(10), OL.NewStartDate, 101),'/','')
								When D.Field6 = 'RFL' And D.Field7 = 'UNX' Then D.Field12
								When OL.NewStartDate <= OL.NewEndDate Then Replace (Convert(VarChar(10), OL.NewEndDate, 101),'/','')
								Else D.Field12
							End,
				Field61 =	Case
								When D.Field6 <> 'RFL' And D.Field7 <> 'UNX' Then Replace (Convert(VarChar(10), OL.NewStartDate, 101),'/','')
								When D.Field6 = 'RFL' And D.Field7 = 'UNX' Then D.Field12
								Else Replace (Convert(VarChar(10), OL.NewEndDate, 101),'/','')
							End,
				Field50 = IsNull (D.Field50,'') + '--' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join #TmpOverlapping OL
			On OL.EventPeriod = D.KeyField1
		Where D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field11 = 'N'

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Build UNX Date Ranges
		*************************************************************************/	
		Set @varLogMsg = 'Build UNX Date Ranges'

		Select
			D.Field2,
			D.Keyfield1,
			Min (Cast (Stuff (stuff(D.Field12,3,0,'/'),6,0,'/') As Date)) As StartDate,
			Max (DateAdd (dd,-1,Cast (Stuff (stuff(D.Field12,3,0,'/'),6,0,'/') As Date))) As EndDate
		Into #TmpUNXRanges
		From DataIOGenericFMLA D
		Where D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field11 = 'N'
			And D.Field20 = 'C'
			And D.Field32 = 1
			And IsNull (D.Field2,'') <> ''
			And D.Field7 = 'UNX'
		Group By
			D.Field2,
			D.Keyfield1

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Build Claim/Leave Date Ranges
		*************************************************************************/	
		Set @varLogMsg = 'Build Claim/Leave Date Ranges'

		Select
			D.Field2,
			D.Keyfield1,
			Min (Cast (Stuff (stuff(D.Field12,3,0,'/'),6,0,'/') As Date)) As StartDate,
			Max (Cast (Stuff (stuff(D.Field12,3,0,'/'),6,0,'/') As Date)) As EndDate
		Into #TmpDateRangesUNX
		From DataIOGenericFMLA D
		Inner Join #TmpUNXRanges UR
			On UR.Field2 = D.Field2
		Where D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field11 = 'N'
			And IsNull (D.Field2,'') <> ''
			And D.Field7 <> 'UNX'
		Group By
			D.Field2,
			D.Keyfield1

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Cancel overlapping LOA/RFL UNX Rows
		*************************************************************************/	
		Set @varLogMsg = 'Cancel overlapping LOA/RFL UNX Rows'

		Update D
			Set Field11 = 'Y',
				Field50 = IsNull (D.Field50,'') + '--' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join #TmpUNXRanges UNX
			On UNX.KeyField1 = D.KeyField1
		Inner Join #TmpDateRangesUNX Dat
			On Dat.Field2 = D.Field2
		Where	D.mapJobId = @intJobID
			And	D.Field7 = 'UNX'
			And D.Field32 = 1
			And (   UNX.StartDate > UNX.EndDate
				 or (	UNX.StartDate < Dat.EndDate
					And UNX.EndDate > Dat.StartDate))

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Cancel overlapping LOA/RFL UNX Rows
		*************************************************************************/	
		Set @varLogMsg = 'Cancel overlapping LOA/RFL UNX Rows'

		Update D
			Set Field11 = 'Y',
				Field50 = IsNull (D.Field50,'') + '--' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join #TmpUNXRanges UNX
			On UNX.KeyField1 = D.KeyField1
		Inner Join #TmpDateRangesUNX Dat
			On Dat.Field2 = D.Field2
		Where	D.mapJobId = @intJobID
			And	D.Field7 = 'UNX'
			And D.Field32 = 1
			And UNX.StartDate < Dat.EndDate
			And UNX.EndDate > Dat.StartDate		

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Error out future dated Leaves except UNX and RFL
		*************************************************************************/	
		Set @varLogMsg = 'Error out future dated Leaves except UNX and RFL'

		Update D
			Set mapErrorCode = Case When IsNull (H.CancellationIndicator,'Y') = 'Y' Then '90' Else Null End,
				Field11 = Case When IsNull (H.CancellationIndicator,'Y') = 'N' Then 'Y' Else D.Field11 End,
				Field5 = Case When IsNull (H.CancellationIndicator,'Y') = 'N' Then H.OriginalLeaveStartDate Else D.Field5 End,
				Field8 = Case When IsNull (H.CancellationIndicator,'Y') = 'N' Then H.ExpectedReturnToWorkDate Else D.Field8 End,
				Field12 = Case When IsNull (H.CancellationIndicator,'Y') = 'N' Then H.ActionReasonEffectiveDate Else D.Field12 End,
				Field22 = 'Future',
				Field50 = IsNull (D.Field50,'') + '--' + @varLogMsg
		From DataIOGenericFMLA D
		Left Join #TmpLastSentRecords H
			On	H.KeyField1 = D.KeyField1
			And H.KeyField2 = D.KeyField2
			And H.KeyField3 = D.KeyField3
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.Field20 = 'L'
			And D.KeyField2 <> 'RFL'
			And D.KeyField3 Not Like 'UNX%'
			And Cast (Stuff (stuff(D.Field12,3,0,'/'),6,0,'/') As Date) > DateAdd (dd,10,@drunDate)

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Error out future dated UNX and RFL Leaves
		*************************************************************************/	
		Set @varLogMsg = 'Error out future dated UNX and RFL Leaves'

		Update D
			Set mapErrorCode = Case When IsNull (H.CancellationIndicator,'Y') = 'Y' Then '90' Else Null End,
				Field11 = Case When IsNull (H.CancellationIndicator,'Y') = 'N' Then 'Y' Else D.Field11 End,
				Field5 = Case When IsNull (H.CancellationIndicator,'Y') = 'N' Then H.OriginalLeaveStartDate Else D.Field5 End,
				Field8 = Case When IsNull (H.CancellationIndicator,'Y') = 'N' Then H.ExpectedReturnToWorkDate Else D.Field8 End,
				Field12 = Case When IsNull (H.CancellationIndicator,'Y') = 'N' Then H.ActionReasonEffectiveDate Else D.Field12 End,
				Field22 = 'Future',
				Field50 = IsNull (D.Field50,'') + '--' + @varLogMsg
		From DataIOGenericFMLA D
		Left Join #TmpLastSentRecords H
			On	H.KeyField1 = D.KeyField1
			And H.KeyField2 = D.KeyField2
			And H.KeyField3 = D.KeyField3
		Left Join DataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And D2.KeyField1 = D.KeyField1
			And D2.KeyField2 = 'RFL'
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
			And D.KeyField2 <> 'RFL'
		Left Join DataIOGenericFMLA DFut
			On	DFut.mapJobId = D.mapJobId
			And	DFut.mapRecordType = D.mapRecordType
			And DFut.mapDirectionFlag = D.mapDirectionFlag
			And DFut.Field2 = D.Field2
			And DFut.KeyField2 <> 'RFL'
			And DFut.KeyField3 Not Like 'UNX%'
			And DFut.Field11 = 'N'
			And (DFut.mapErrorCode Is Null And Cast (Stuff (stuff(DFut.Field12,3,0,'/'),6,0,'/') As Date) <= DateAdd (dd,10,@drunDate))
			And Cast (Stuff (stuff(DFut.Field12,3,0,'/'),6,0,'/') As Date) >= Cast (Stuff (stuff(D.Field12,3,0,'/'),6,0,'/') As Date)
			And DFut.KeyField1 <> D.KeyField1
		Left Join DataIOGenericFMLA DSTP
			On	DSTP.mapJobId = D.mapJobId
			And	DSTP.mapRecordType = D.mapRecordType
			And DSTP.mapDirectionFlag = D.mapDirectionFlag
			And DSTP.Field2 = D.Field2
			And DSTP.KeyField2 <> 'RFL'
			And DSTP.KeyField3 = 'STP'
			And DSTP.Field11 = 'N'
			And DSTP.mapErrorCode Is Null
			And Cast (Stuff (stuff(DSTP.Field12,3,0,'/'),6,0,'/') As Date) <= @drunDate
			And DSTP.Keyfield1 = D.KeyField1
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.Field20 = 'L'
			And (	D.KeyField2 = 'RFL'
				 or D.KeyField3 Like 'UNX%')
			And (   (D.KeyField2 = 'RFL' and Cast (Stuff (stuff(D.Field12,3,0,'/'),6,0,'/') As Date) > DateAdd (dd,-8,@drunDate))
				 or (D.KeyField3 Like 'UNX%' And Cast (Stuff (stuff(D.Field12,3,0,'/'),6,0,'/') As Date) > DateAdd (dd,-8,@drunDate)))
			And D.Field9 Is Null
			And DFut.KeyField1 Is Null
			And DSTP.KeyField1 Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Error out future dated PTO Claims
		*************************************************************************/	
		Set @varLogMsg = 'Error out future dated PTO Claims'

		Update D
			Set mapErrorCode = Case When IsNull (H.CancellationIndicator,'Y') = 'Y' Then '90' Else Null End,
				Field11 = Case When IsNull (H.CancellationIndicator,'Y') = 'N' Then 'Y' Else D.Field11 End,
				Field5 = Case When IsNull (H.CancellationIndicator,'Y') = 'N' Then H.OriginalLeaveStartDate Else D.Field5 End,
				Field8 = Case When IsNull (H.CancellationIndicator,'Y') = 'N' Then H.ExpectedReturnToWorkDate Else D.Field8 End,
				Field12 = Case When IsNull (H.CancellationIndicator,'Y') = 'N' Then H.ActionReasonEffectiveDate Else D.Field12 End,
				Field22 = 'Future',
				Field50 = IsNull (D.Field50,'') + '--' + @varLogMsg
		From DataIOGenericFMLA D
		Left Join #TmpLastSentRecords H
			On	H.KeyField1 = D.KeyField1
			And H.KeyField2 = D.KeyField2
			And H.KeyField3 = D.KeyField3
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.Field20 = 'C'
			And D.KeyField3 = 'PTO'
			And Cast (Stuff (stuff(D.Field5,3,0,'/'),6,0,'/') As Date) > DateAdd (dd,10,@drunDate)

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Error out future dated Claims except UNX and RFL
		*************************************************************************/	
		Set @varLogMsg = 'Error out future dated Claims except UNX and RFL'

		Select *
		Into #DataIOGenericFMLAFDClaims
		From DataIOGenericFMLA
		Where	mapJobId = @intJobID
			And mapRecordType = 'DT'

		Update D
			Set mapErrorCode = Case When IsNull (H.CancellationIndicator,'Y') = 'Y' Then '90' Else Null End,
				Field11 = Case When IsNull (H.CancellationIndicator,'Y') = 'N' Then 'Y' Else D.Field11 End,
				Field5 = Case When IsNull (H.CancellationIndicator,'Y') = 'N' Then H.OriginalLeaveStartDate Else D.Field5 End,
				Field8 = Case When IsNull (H.CancellationIndicator,'Y') = 'N' Then H.ExpectedReturnToWorkDate Else D.Field8 End,
				Field12 = Case When IsNull (H.CancellationIndicator,'Y') = 'N' Then H.ActionReasonEffectiveDate Else D.Field12 End,
				Field22 = 'Future',
				Field50 = IsNull (D.Field50,'') + '--' + @varLogMsg
		From DataIOGenericFMLA D
		Left Join #TmpLastSentRecords H
			On	H.KeyField1 = D.KeyField1
			And H.KeyField2 = D.KeyField2
			And H.KeyField3 = D.KeyField3
		Left Join #DataIOGenericFMLAFDClaims DPTO
			On	DPTO.mapJobId = D.mapJobId
			And	DPTO.mapRecordType = D.mapRecordType
			And DPTO.mapDirectionFlag = D.mapDirectionFlag
			And DPTO.Keyfield1 = D.KeyField1
			And DPTO.Field7 = 'PTO'
			And DPTO.mapErrorCode Is Null
			And DPTO.Field11 = 'N'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.Field20 = 'C'
			And D.KeyField2 <> 'RFL'
			And D.KeyField3 Not Like 'UNX%'
			And D.KeyField3 <> 'PTO'
			And (   Cast (Stuff (stuff(D.Field12,3,0,'/'),6,0,'/') As Date) > DateAdd (dd,10,@drunDate)
				 And Not (   DPTO.KeyField1 Is Not Null
					 And Cast (Stuff (stuff(D.Field12,3,0,'/'),6,0,'/') As Date) = (Select Min (Cast (Stuff (stuff(D2.Field12,3,0,'/'),6,0,'/') As Date))
																					From #DataIOGenericFMLAFDClaims D2
																					Where D2.mapJobId = @intJobID
																						And	D2.mapRecordType = 'DT'
																						And D2.mapDirectionFlag = 0
																						And D2.mapErrorCode Is Null
																						And D2.Field20 = 'C'
																						And D2.Keyfield1 = D.KeyField1
																						And D2.KeyField2 <> 'RFL'
																						And D2.KeyField3 Not Like 'UNX%'
																						And D2.Field7 <> 'PTO')))

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Error out future dated UNX and RFL Claims
		*************************************************************************/	
		Set @varLogMsg = 'Error out future dated UNX and RFL Claims'

		Select *
		Into #DataIOGenericFMLAFDUNXClaims
		From DataIOGenericFMLA
		Where	mapJobId = @intJobID
			And mapRecordType = 'DT'

		Update D
			Set mapErrorCode = Case When IsNull (H.CancellationIndicator,'Y') = 'Y' Then '90' Else Null End,
				Field11 = Case When IsNull (H.CancellationIndicator,'Y') = 'N' Then 'Y' Else D.Field11 End,
				Field5 = Case When IsNull (H.CancellationIndicator,'Y') = 'N' Then H.OriginalLeaveStartDate Else D.Field5 End,
				Field8 = Case When IsNull (H.CancellationIndicator,'Y') = 'N' Then H.ExpectedReturnToWorkDate Else D.Field8 End,
				Field12 = Case When IsNull (H.CancellationIndicator,'Y') = 'N' Then H.ActionReasonEffectiveDate Else D.Field12 End,
				Field22 = 'Future',
				Field50 = IsNull (D.Field50,'') + '--' + @varLogMsg
		From DataIOGenericFMLA D
		Left Join #TmpLastSentRecords H
			On	H.KeyField1 = D.KeyField1
			And H.KeyField2 = D.KeyField2
			And H.KeyField3 = D.KeyField3
		Left Join #DataIOGenericFMLAFDUNXClaims DFut
			On	DFut.mapJobId = D.mapJobId
			And	DFut.mapRecordType = D.mapRecordType
			And DFut.mapDirectionFlag = D.mapDirectionFlag
			And DFut.Field2 = D.Field2
			And DFut.KeyField2 <> 'RFL'
			And DFut.KeyField3 Not Like 'UNX%'
			And DFut.mapErrorCode Is Null
			And Cast (Stuff (stuff(DFut.Field12,3,0,'/'),6,0,'/') As Date) >= Cast (Stuff (stuff(D.Field12,3,0,'/'),6,0,'/') As Date)
			And DFut.Field11 = 'N'
		Left Join DataIOGenericFMLA DSTP
			On	DSTP.mapJobId = D.mapJobId
			And	DSTP.mapRecordType = D.mapRecordType
			And DSTP.mapDirectionFlag = D.mapDirectionFlag
			And DSTP.Field2 = D.Field2
			And DSTP.KeyField2 <> 'RFL'
			And DSTP.KeyField3 = 'STP'
			And DSTP.Field11 = 'N'
			And DSTP.mapErrorCode Is Null
			And Cast (Stuff (stuff(DSTP.Field12,3,0,'/'),6,0,'/') As Date) <= @drunDate
			And DSTP.Keyfield1 = D.KeyField1
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.Field20 = 'C'
			And (	D.KeyField2 = 'RFL'
				 or D.KeyField3 Like 'UNX%')
			And D.KeyField3 <> 'PTO'
			And (   (D.KeyField2 = 'RFL' and Cast (Stuff (stuff(D.Field12,3,0,'/'),6,0,'/') As Date) > DateAdd (dd,-8,@drunDate))
				 or (D.KeyField3 Like 'UNX%' And Cast (Stuff (stuff(D.Field12,3,0,'/'),6,0,'/') As Date) > DateAdd (dd,-8,@drunDate)))
			And DFut.KeyField1 Is Null
			And DSTP.KeyField1 Is Null
			And IsNull (Cast (Stuff (stuff(D.Field9,3,0,'/'),6,0,'/') As Date),@drunDate)  >= @drunDate

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


		/*************************************************************************
		Error out Leaves shorter than 5 days
		*************************************************************************/	
		Set @varLogMsg = 'Error out Leaves shorter than ' + Convert (VarChar, @MinLength) + ' days'

		Select
			D.Field13,
			Sum (DateDiff (dd,Stuff (stuff(D.Field5,3,0,'/'),6,0,'/'), Stuff (stuff(IsNull (D.Field9,D.Field8),3,0,'/'),6,0,'/'))) As NumDays
		Into #TmpLeaveLength
		From DataIOGenericFMLA D
		Where
				D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.KeyField2 = 'RFL'
			And D.KeyField3 Not Like 'UNX%'
			And D.KeyField3 Not Like 'PFL%'
			And D.Field11 = 'N'
		Group By Field13

		Update D
			Set Field11 = 'Y',
				Field50 = IsNull (D.Field50,'') + '--' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join #TmpLeaveLength LL
			On	LL.Field13 = D.Field13
			And	LL.NumDays < @MinLength
		Where
				D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field20 = 'L'
			And D.KeyField3 Not Like 'PFL%'

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Only send Confirmed RTW Date on STP Row
		*************************************************************************/	
		Set @varLogMsg = 'Only send Confirmed RTW Date on STP Row'

		Update D
			Set D.Field9 = Null,
				Field12 = D.Field60,
				Field50 = IsNull (D.Field50,'') + '--' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join DataIOGenericFMLA DSTP
			On	DSTP.mapJobID = @intJobID
			And DSTP.mapRecordType = 'DT'
			And DSTP.mapDirectionFlag = 0
			And DSTP.Keyfield1 = D.KeyField1
			And DSTP.KeyField2 = 'RFL'
			And DSTP.KeyField3 = 'STP'
			And DSTP.Field11 = 'N'
		Where D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.KeyField2 = 'RFL'
			And D.KeyField3 <> 'STP'
			And D.Field31 = 1

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Store only 1 RTW Date for Employee
		*************************************************************************/	
		Set @varLogMsg = 'Store only 1 RTW Date for Employee'

		Select
			D.Field2 As EmployeeId,
			D.Field13 As CaseNumber,
			D.KeyField1 As KeyField1,
			D.KeyField2 As KeyField2,
			D.KeyField3 As KeyField3,
			D.Field9 As ActualRTWDate,
			Cast (Stuff (stuff(D2.Field12,3,0,'/'),6,0,'/') As Date) As EffectiveDate
			Into #Tmp
		From DataIOGenericFMLA D (NoLock)
		Inner Join DataIOGenericFMLA D2 (NoLock)
			On	D2.mapJobID = @intJobID
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
			And D2.mapErrorCode Is Null
			And D2.KeyField1 = D.KeyField1
			And D2.Field6 <> 'RFL'
			And D2.KeyField3 = D.KeyField3
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.Field6 = 'RFL'
			And D.Field9 Is Not Null
			And D.Field11 = 'N'
			And Len (D.KeyField3) = 3

		Select *
		Into #TmpDupRTW
		From #Tmp T
		Where (Select Count (*) From #Tmp T2 Where T2.CaseNumber = T.CaseNumber And T2.ActualRTWDate = T.ActualRTWDate) > 1
			And T.EffectiveDate <> (Select Top 1 T2.EffectiveDate From #Tmp T2 Where T2.CaseNumber = T.CaseNumber And T2.ActualRTWDate = T.ActualRTWDate Order By Case When T2.KeyField3 = 'WRC' Then 0 Else 1 End, T2.EffectiveDate Desc)

		Update D
			Set D.Field9 = Null,
				Field12 = IsNull (Field61,Field60),
				Field50 = IsNull (D.Field50,'') + '--' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join #TmpDupRTW TRTW
			On	TRTW.KeyField1 = D.KeyField1
			And	TRTW.KeyField2 = D.KeyField2
			And	TRTW.KeyField3 = D.KeyField3
		Where D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Error out UNX row if STP row exists
		*************************************************************************/	
		Set @varLogMsg = 'Error out UNX row if STP row exists'

		Update D
			Set Field11 = 'Y'
		From DataIOGenericFMLA D
		Inner Join DataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And D2.KeyField1 = D.KeyField1
			And D2.KeyField2 = 'LOA'
			And D2.keyfield3 = 'STP'
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
			And D2.Field11 = 'N'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.KeyField2 = 'LOA'
			And D.KeyField3 = 'UNX'

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
		/*************************************************************************
		Update Email Subject
		*************************************************************************/	
		Set @varLogMsg = 'Update Email Subject'

		Update S
			Set Content = 'AMBEN Unum Daily Change File ' + Replace (Convert (VarChar,GetDATE(),101),'/','')
		From mapJobsEmailSubject S
		Where emailSubjectID = 79
	
		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	End Try

	Begin Catch
		 Select @varSPName = OBJECT_NAME(@@PROCID)
		 
		 -- Store the Error Message in the var 
		 Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar) 
		 
		 --This will Raise the Error with the SP Name :: Error Message Set Above 
		 Set @varMessage = @varSPName + ' :: ' + ISNull(@varMessage,'') 
		 
		 /************************************************************************* 
		 Log Error and Conclude Job Logging to mapDataProcessorMonitor 
		 *************************************************************************/ 
		 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0,0 
		 
		 RaisError(@varMessage, 16, 1) 
	End Catch

End
Go

Exec dba.stagetodbo
Go