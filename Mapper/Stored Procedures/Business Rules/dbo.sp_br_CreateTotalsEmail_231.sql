Create Procedure stage.sp_br_CreateTotalsEmail_231 (@emailBodyID int)

As Begin

	Declare @tableStart VarChar(200) = '<html><body><span style=''font-family:"Verdana",sans-serif''><table style=''width:400pt;margin-left:5.65pt;border-collapse:collapse''>'
	Declare @RowStart VarChar (200) = '<tr>'
	Declare @HeaderCellStart VarChar (200) = '<td style=''border:solid windowtext 1.0pt''><p align=center style=''text-align:center''><b>'
	Declare @HeaderCellEnd VarChar (200) = '</b></p></td>'
	Declare @CellStart VarChar (200) = '<td style=''border:solid windowtext 1.0pt;Width: 30''><p>'
	Declare @DateCellStart VarChar (200) = '<td style=''border:solid windowtext 1.0pt;Width: 80''><p>'
	Declare @CellEnd VarChar (20) = '</p></td>'
	Declare @RowEnd VarChar (10) = '</tr>'
	Declare @tableEnd VarChar(10) = '</table></span></body></html>'


	Declare @Tmp Table (
		intmapJobId Int,
		intmapPartyId Int,
		mapJobId VarChar (1024),
		mapPartyId VarChar (1024),
		LoadDate VarChar (1024),
		PriorLoadDate VarChar (1024),
		TotalRows VarChar (1024),
		PriorTotal VarChar (1024),
		Diff VarChar (1024)
	)

	Insert Into @Tmp
	Select
		H.mapJobId,
		H.mapPartyId,
		@RowStart + @CellStart + Cast (H.mapJobId As VarChar(255)) + @CellEnd,
		@CellStart + Cast (H.mapPartyId As VarChar) + @CellEnd,
		@DateCellStart + Format (H.mapLoadDate ,'dd-MMM-yyyy') + @CellEnd,
		@DateCellStart + Format (H2.mapLoadDate ,'dd-MMM-yyyy') + @CellEnd,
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
		@CellStart + Format ((H.FMLEventCount +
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
			H.FMLACtionHistoryCount) -
			(H2.FMLEventCount +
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
			H2.FMLACtionHistoryCount),'###,##0') + @CellEnd + @RowEnd
	From mapJobFMLLoad_231History H
	Inner Join mapJobFMLLoad_231History H2
		On	H2.mapJobId = H.mapJobId
		And H2.mapPartyId = H.mapPartyId
		And H2.maploaddate = (Select Max (H3.maploaddate)
							From mapJobFMLLoad_231History H3
								Where	H3.mapJobId = H2.mapJobId
									And H3.mapPartyId = H2.mapPartyId
									And Cast (H3.mapLoadDate As Date) < Cast (H.mapLoadDate As Date))
	Where Cast (H.mapLoadDate As Date) =  Cast (GetDate () As Date)

	Insert Into @Tmp
	Select
		-1,
		-1,
		@tableStart + @RowStart + @HeaderCellStart + 'Job' + @HeaderCellEnd,
		@HeaderCellStart + 'Party' + @HeaderCellEnd,
		@HeaderCellStart + 'Load Date' + @HeaderCellEnd,
		@HeaderCellStart + 'Prior Load Date' + @HeaderCellEnd,
		@HeaderCellStart + 'Total Rows' + @HeaderCellEnd,
		@HeaderCellStart + 'Prior Total' + @HeaderCellEnd,
		@HeaderCellStart + 'Difference ' + @HeaderCellEnd + @RowEnd

	Declare @Tmp2 Table (
		RowNo Int Identity (1,1),
		DataRow VarChar (Max))

	Insert Into @Tmp2		
	Select
		mapJobId + 
		mapPartyId + 
		LoadDate + 
		PriorLoadDate + 
		TotalRows + 
		PriorTotal +
		Diff
	From @Tmp H
	Order By intmapJobId

	Update mapjobsemailbody
	Set Content = ''
	Where emailBodyID = @emailBodyID

	Declare @I Int = 1
	Declare @J Int 

	Select @J = Max (RowNo) From @Tmp2

	While @I < @J Begin
	
		Update B
		Set Content = B.Content + T.DataRow
		From mapjobsemailbody B
		Inner Join @Tmp2 T
			On T.RowNo = @I
		Where B.emailBodyID = @emailBodyID

		Set @I = @I + 1

	End

End
Go

Exec DBA.StageToDbo
Go