Create Procedure stage.sp_get_EmailList_NavilinkLoad
	(
		@intJobID int
	)

As
Begin

/*************************************************************************
Purpose : Returns list of files and Email to addresses for ETS Email Burst report
Inputs :
Returns : None
Created : 29-Sep-2017
History :

*************************************************************************/

	Declare @tableStart VarChar(100) = '<html><body><table style=''width:296.75pt;margin-left:5.65pt;border-collapse:collapse''>'
	Declare @RowStart VarChar (10) = '<tr>'
	Declare @HeaderCellStart VarChar (200) = '<td style=''border:solid windowtext 1.0pt''><p align=center style=''text-align:center''><b><span style=''font-family:"Verdana",sans-serif''>'
	Declare @HeaderCellEnd VarChar (50) = '</span></b></p></td>'
	Declare @CellStart VarChar (200) = '<td style=''border:solid windowtext 1.0pt''><p><span style=''font-family:"Verdana",sans-serif; color:black''>'
	Declare @CellEnd VarChar (20) = '</span></p></td>'
	Declare @RowEnd VarChar (10) = '</tr>'
	Declare @tableEnd VarChar(10) = '</table></body></html>'

	Declare @Tmp Table (
		mapJobId VarChar (255),
		mapPartyId VarChar (255),
		LoadDate VarChar (255),
		PriorLoadDate VarChar (255),
		TotalRows VarChar (255),
		PriorTotal VarChar (255),
		Event VarChar (255),
		PriorEvent VarChar (255),
		EventSTDClaim VarChar (255),
		PriorEventSTDClaim VarChar (255),
		EventWorkSchedule VarChar (255),
		PriorEventWorkSchedule VarChar (255),
		EmployeeIndividual VarChar (255),
		PriorEmployeeIndividual VarChar (255),
		EmployeeAddres VarChar (255),
		PriorEmployeeAddres VarChar (255),
		EmployeeTaxPayer VarChar (255),
		PriorEmployeeTaxPayer VarChar (255),
		EmployeeEmploymentInfo VarChar (255),
		PriorEmployeeEmploymentInfo VarChar (255),
		EventLeavePeriod VarChar (255),
		PriorEventLeavePeriod VarChar (255),
		EventLeavePeriodIntermittentAbsence VarChar (255),
		PriorEventLeavePeriodIntermittentAbsence VarChar (255),
		EventLeavePeriodProtectionStatus VarChar (255),
		PriorEventLeavePeriodProtectionStatus VarChar (255),
		EventProtectionEligibility VarChar (255),
		PriorEventProtectionEligibility VarChar (255),
		ActionHistory VarChar (255),
		PriorActionHistory VarChar (255),
		RefReasonForLeave VarChar (255),
		PriorRefReasonForLeave VarChar (255),
		RefReasonForLeaveDetail VarChar (255),
		PriorRefReasonForLeaveDetail VarChar (255),
		RefLeavePeriodClassification VarChar (255),
		RefPriorLeavePeriodClassification VarChar (255),
		RefLeavePeriodProtectionType VarChar (255),
		PriorRefLeavePeriodProtectionType VarChar (255),
		RefProtectionStatusReason VarChar (255),
		PriorRefProtectionStatusReason VarChar (255),
		PolicyHolderReportGroup VarChar (255),
		PriorPolicyHolderReportGroup VarChar (255)
	)

	Insert Into @Tmp
	Select
		@RowStart + @CellStart + Cast (H.mapJobId As VarChar(255)) + @CellEnd,
		@CellStart + Cast (H.mapPartyId As VarChar) + @CellEnd,
		@CellStart + Format (H.mapLoadDate ,'dd-MMM-yyyy') + @CellEnd,
		@CellStart + Format (H2.mapLoadDate ,'dd-MMM-yyyy') + @CellEnd,
		@CellStart + Format (H.FMLEventCount +
			H.FMLEventSTDClaimCount +
			H.FMLRefReasonForLeaveCount +
			H.FMLRefReasonForLeaveDetailedCount +
			H.FMLEventWorkScheduleCount +
			H.FMLEmployeeIndividualCount +
			H.FMLEmployeeAddressCount +
			H.FMLEmployeeTaxPayerCount +
			H.FMLEmployeeEmploymentInfoCount +
			H.FMLPolicyHolderReportGroupCount +
			H.FMLEventLeavePeriodCount +
			H.FMLEventLeavePeriodIntermittentAbsenceCount +
			H.FMLRefLeavePeriodClassificationCount +
			H.FMLEventLeavePeriodProtectionStatusCount +
			H.FMLRefLeavePeriodProtectionTypeCount +
			H.FMLRefProtectionStatusReasonCount +
			H.FMLEventProtectionEligibilityCount +
			H.FMLACtionHistoryCount,'###,##0') + @CellEnd,
		@CellStart + Format (H2.FMLEventCount +
			H2.FMLEventSTDClaimCount +
			H2.FMLRefReasonForLeaveCount +
			H2.FMLRefReasonForLeaveDetailedCount +
			H2.FMLEventWorkScheduleCount +
			H2.FMLEmployeeIndividualCount +
			H2.FMLEmployeeAddressCount +
			H2.FMLEmployeeTaxPayerCount +
			H2.FMLEmployeeEmploymentInfoCount +
			H2.FMLPolicyHolderReportGroupCount +
			H2.FMLEventLeavePeriodCount +
			H2.FMLEventLeavePeriodIntermittentAbsenceCount +
			H2.FMLRefLeavePeriodClassificationCount +
			H2.FMLEventLeavePeriodProtectionStatusCount +
			H2.FMLRefLeavePeriodProtectionTypeCount +
			H2.FMLRefProtectionStatusReasonCount +
			H2.FMLEventProtectionEligibilityCount +
			H2.FMLACtionHistoryCount,'###,##0') + @CellEnd,
		@CellStart + Format (H.FMLEventCount,'###,##0') + @CellEnd,
		@CellStart + Format (H2.FMLEventCount,'###,##0') + @CellEnd,
		@CellStart + Format (H.FMLEventSTDClaimCount,'###,##0') + @CellEnd,
		@CellStart + Format (H2.FMLEventSTDClaimCount,'###,##0') + @CellEnd,
		@CellStart + Format (H.FMLEventWorkScheduleCount,'###,##0') + @CellEnd,
		@CellStart + Format (H2.FMLEventWorkScheduleCount,'###,##0') + @CellEnd,
		@CellStart + Format (H.FMLEmployeeIndividualCount,'###,##0') + @CellEnd,
		@CellStart + Format (H2.FMLEmployeeIndividualCount,'###,##0') + @CellEnd,
		@CellStart + Format (H.FMLEmployeeAddressCount,'###,##0') + @CellEnd,
		@CellStart + Format (H2.FMLEmployeeAddressCount,'###,##0') + @CellEnd,
		@CellStart + Format (H.FMLEmployeeTaxPayerCount,'###,##0') + @CellEnd,
		@CellStart + Format (H2.FMLEmployeeTaxPayerCount,'###,##0') + @CellEnd,
		@CellStart + Format (H.FMLEmployeeEmploymentInfoCount,'###,##0') + @CellEnd,
		@CellStart + Format (H2.FMLEmployeeEmploymentInfoCount,'###,##0') + @CellEnd,
		@CellStart + Format (H.FMLEventLeavePeriodCount,'###,##0') + @CellEnd,
		@CellStart + Format (H2.FMLEventLeavePeriodCount,'###,##0') + @CellEnd,
		@CellStart + Format (H.FMLEventLeavePeriodIntermittentAbsenceCount,'###,##0') + @CellEnd,
		@CellStart + Format (H2.FMLEventLeavePeriodIntermittentAbsenceCount,'###,##0') + @CellEnd,
		@CellStart + Format (H.FMLEventLeavePeriodProtectionStatusCount,'###,##0') + @CellEnd,
		@CellStart + Format (H2.FMLEventLeavePeriodProtectionStatusCount,'###,##0') + @CellEnd,
		@CellStart + Format (H.FMLEventProtectionEligibilityCount,'###,##0') + @CellEnd,
		@CellStart + Format (H2.FMLEventProtectionEligibilityCount,'###,##0') + @CellEnd,
		@CellStart + Format (H.FMLActionHistoryCount,'###,##0') + @CellEnd,
		@CellStart + Format (H2.FMLActionHistoryCount,'###,##0') + @CellEnd,
		@CellStart + Format (H.FMLRefReasonForLeaveCount,'###,##0') + @CellEnd,
		@CellStart + Format (H2.FMLRefReasonForLeaveCount,'###,##0') + @CellEnd,
		@CellStart + Format (H.FMLRefReasonForLeaveDetailedCount,'###,##0') + @CellEnd,
		@CellStart + Format (H2.FMLRefReasonForLeaveDetailedCount,'###,##0') + @CellEnd,
		@CellStart + Format (H.FMLRefLeavePeriodClassificationCount,'###,##0') + @CellEnd,
		@CellStart + Format (H2.FMLRefLeavePeriodClassificationCount,'###,##0') + @CellEnd,
		@CellStart + Format (H.FMLRefLeavePeriodProtectionTypeCount,'###,##0') + @CellEnd,
		@CellStart + Format (H2.FMLRefLeavePeriodProtectionTypeCount,'###,##0') + @CellEnd,
		@CellStart + Format (H.FMLRefProtectionStatusReasonCount,'###,##0') + @CellEnd,
		@CellStart + Format (H2.FMLRefProtectionStatusReasonCount,'###,##0') + @CellEnd,
		@CellStart + Format (H.FMLPolicyHolderReportGroupCount,'###,##0') + @CellEnd,
		@CellStart + Format (H2.FMLPolicyHolderReportGroupCount,'###,##0')  + @CellEnd + @RowEnd
	From mapJobFMLLoadHistory H
	Inner Join mapJobFMLLoadHistory H2
		On	H2.mapJobId = H.mapJobId
		And H2.mapPartyId = H.mapPartyId
		And H2.maploaddate = (Select Max (H3.maploaddate)
							From mapJobFMLLoadHistory H3
								Where	H3.mapJobId = H2.mapJobId
									And H3.mapPartyId = H2.mapPartyId
									And Cast (H3.mapLoadDate As Date) < Cast (H.mapLoadDate As Date))
	Where Cast (H.mapLoadDate As Date) =  Cast (GetDate () As Date)

/*
@tableStart
@RowStart
@HeaderCellStart + 
 + @HeaderCellEnd
 
+ @CellEnd
+ @RowEnd
+ @tableEnd

*/

	Insert Into @Tmp
	Select
		@tableStart + @RowStart + @HeaderCellStart + 'Job' + @HeaderCellEnd,
		@HeaderCellStart + 'Party' + @HeaderCellEnd,
		@HeaderCellStart + 'Load Date' + @HeaderCellEnd,
		@HeaderCellStart + 'Prior Load Date' + @HeaderCellEnd,
		@HeaderCellStart + 'Total Rows' + @HeaderCellEnd,
		@HeaderCellStart + 'Prior Total' + @HeaderCellEnd,
		@HeaderCellStart + 'Event' + @HeaderCellEnd,
		@HeaderCellStart + 'Prior Event' + @HeaderCellEnd,
		@HeaderCellStart + 'Event STD Claim' + @HeaderCellEnd,
		@HeaderCellStart + 'Prior Event STD Claim' + @HeaderCellEnd,
		@HeaderCellStart + 'Event Work Schedule' + @HeaderCellEnd,
		@HeaderCellStart + 'Prior Event Work Schedule' + @HeaderCellEnd,
		@HeaderCellStart + 'Employee Individual' + @HeaderCellEnd,
		@HeaderCellStart + 'Prior Employee Individual' + @HeaderCellEnd,
		@HeaderCellStart + 'Employee Address' + @HeaderCellEnd,
		@HeaderCellStart + 'Prior Employee Address' + @HeaderCellEnd,
		@HeaderCellStart + 'Employee Tax Payer' + @HeaderCellEnd,
		@HeaderCellStart + 'Prior Employee Tax Payer' + @HeaderCellEnd,
		@HeaderCellStart + 'Employee Employment Info' + @HeaderCellEnd,
		@HeaderCellStart + 'Prior Employee Employment Info' + @HeaderCellEnd,
		@HeaderCellStart + 'Event Leave Period' + @HeaderCellEnd,
		@HeaderCellStart + 'Prior Event Leave Period' + @HeaderCellEnd,
		@HeaderCellStart + 'Event Leave Period Intermittent Absence' + @HeaderCellEnd,
		@HeaderCellStart + 'Prior Event Leave Period Intermittent Absence' + @HeaderCellEnd,
		@HeaderCellStart + 'Event Leave Period Protection Status' + @HeaderCellEnd,
		@HeaderCellStart + 'Prior Event Leave Period Protection Status' + @HeaderCellEnd,
		@HeaderCellStart + 'Event Protection Eligibility' + @HeaderCellEnd,
		@HeaderCellStart + 'Prior Event Protection Eligibility' + @HeaderCellEnd,
		@HeaderCellStart + 'Action History' + @HeaderCellEnd,
		@HeaderCellStart + 'Prior Action History' + @HeaderCellEnd,
		@HeaderCellStart + 'Ref Reason For Leave ' + @HeaderCellEnd,
		@HeaderCellStart + 'Prior Ref Reason For Leave ' + @HeaderCellEnd,
		@HeaderCellStart + 'Ref Reason For Leave Detail' + @HeaderCellEnd,
		@HeaderCellStart + 'Prior Ref Reason For Leave Detail' + @HeaderCellEnd,
		@HeaderCellStart + 'Ref Leave Period Classification' + @HeaderCellEnd,
		@HeaderCellStart + 'PriorRef Leave Period Classification' + @HeaderCellEnd,
		@HeaderCellStart + 'Ref Leave Period Protection Type' + @HeaderCellEnd,
		@HeaderCellStart + 'Prior Ref Leave Period Protection Type' + @HeaderCellEnd,
		@HeaderCellStart + 'Ref Protection Status Reason' + @HeaderCellEnd,
		@HeaderCellStart + 'Prior Ref Protection Status Reason' + @HeaderCellEnd,
		@HeaderCellStart + 'Policy Holder Report Group' + @HeaderCellEnd,
		@HeaderCellStart + 'Prior Policy Holder Report Group' + @HeaderCellEnd + @RowEnd

	Update @Tmp
		Set PriorPolicyHolderReportGroup = PriorPolicyHolderReportGroup + @tableEnd
	Where mapJobId = (Select max (mapJobId) From @Tmp)

	Select
		mapJobId,
		mapPartyId,
		LoadDate,
		PriorLoadDate,
		TotalRows,
		PriorTotal,
		Event,
		PriorEvent,
		EventSTDClaim,
		PriorEventSTDClaim,
		EventWorkSchedule,
		PriorEventWorkSchedule,
		EmployeeIndividual,
		PriorEmployeeIndividual,
		EmployeeAddres,
		PriorEmployeeAddres,
		EmployeeTaxPayer,
		PriorEmployeeTaxPayer,
		EmployeeEmploymentInfo,
		PriorEmployeeEmploymentInfo,
		EventLeavePeriod,
		PriorEventLeavePeriod,
		EventLeavePeriodIntermittentAbsence,
		PriorEventLeavePeriodIntermittentAbsence,
		EventLeavePeriodProtectionStatus,
		PriorEventLeavePeriodProtectionStatus,
		EventProtectionEligibility,
		PriorEventProtectionEligibility,
		ActionHistory,
		PriorActionHistory,
		RefReasonForLeave,
		PriorRefReasonForLeave,
		RefReasonForLeaveDetail,
		PriorRefReasonForLeaveDetail,
		RefLeavePeriodClassification,
		RefPriorLeavePeriodClassification,
		RefLeavePeriodProtectionType,
		PriorRefLeavePeriodProtectionType,
		RefProtectionStatusReason,
		PriorRefProtectionStatusReason,
		PolicyHolderReportGroup,
		PriorPolicyHolderReportGroup
	From @Tmp H
	Order By
		Case H.mapjobid When 'mapjobid' Then 0 Else 1 End,
		H.mapjobid,
		H.mapPartyId

End

go
dba.stagetodbo
go
