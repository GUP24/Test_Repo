create procedure stage.Util_CopySourceTablesToNewJobAndScrubPII @OldJobID int, @NewJobID int, @mapJobDataConfigDetailID int = -1 as

set nocount on

--begin transaction

	create table #FileLoadLogIDsMissing
	(
		mapFileLoadLogID int primary key
	)

	create table #FileLoadLogIDsNoLongerInSource
	(
		mapFileLoadLogID int primary key
	)

	insert into #FileLoadLogIDsMissing
	select distinct top 20 mapFileLoadLogID
	from FMLEmployeeTaxPayer
	where mapJobID = @OldJobID
	and not exists (select *
					from FMLEmployeeTaxPayer FMLEmployeeTaxPayer2
					where FMLEmployeeTaxPayer2.mapJobID = @NewJobID
					and FMLEmployeeTaxPayer.mapFileLoadLogID = FMLEmployeeTaxPayer2.mapFileLoadLogID)
	order by mapFileLoadLogID desc

	insert into #FileLoadLogIDsNoLongerInSource
	select distinct mapFileLoadLogID
	from FMLEmployeeTaxPayer
	where mapJobID = @NewJobID
	and exists (select *
				from mapDataProcessorMonitor
				where mapDataProcessorMonitor.mapJobsID = @OldJobID
					and mapDataProcessorMonitor.mapFileLoadLogID = FMLEmployeeTaxPayer.mapFileLoadLogID)
	and not exists (select *
					from FMLEmployeeTaxPayer FMLEmployeeTaxPayer2
					where FMLEmployeeTaxPayer2.mapJobID = @OldJobID
					and FMLEmployeeTaxPayer.mapFileLoadLogID = FMLEmployeeTaxPayer2.mapFileLoadLogID)
	order by mapFileLoadLogID desc

	delete
	from [FMLEmployeeTaxPayer]
	where mapJobID = @NewJobID
	and exists (select *
				from #FileLoadLogIDsNoLongerInSource
				where [FMLEmployeeTaxPayer].mapFileLoadLogID = #FileLoadLogIDsNoLongerInSource.mapFileLoadLogID)

	raiserror('delete from [FMLEmployeeTaxPayer]',0,1) with nowait

	delete
	from [FMLEvent]
	where mapJobID = @NewJobID
	and exists (select *
				from #FileLoadLogIDsNoLongerInSource
				where [FMLEvent].mapFileLoadLogID = #FileLoadLogIDsNoLongerInSource.mapFileLoadLogID)

	raiserror('delete from [FMLEvent]',0,1) with nowait

	delete
	from [FMLEventLeavePeriod]
	where mapJobID = @NewJobID
	and exists (select *
				from #FileLoadLogIDsNoLongerInSource
				where [FMLEventLeavePeriod].mapFileLoadLogID = #FileLoadLogIDsNoLongerInSource.mapFileLoadLogID)

	raiserror('delete from [FMLEventLeavePeriod]',0,1) with nowait

	delete
	from [FMLEventLeavePeriodProtectionStatus]
	where mapJobID = @NewJobID
	and exists (select *
				from #FileLoadLogIDsNoLongerInSource
				where [FMLEventLeavePeriodProtectionStatus].mapFileLoadLogID = #FileLoadLogIDsNoLongerInSource.mapFileLoadLogID)

	raiserror('delete from [FMLEventLeavePeriodProtectionStatus]',0,1) with nowait

	delete
	from [FMLRefLeavePeriodClassification]
	where mapJobID = @NewJobID
	and exists (select *
				from #FileLoadLogIDsNoLongerInSource
				where [FMLRefLeavePeriodClassification].mapFileLoadLogID = #FileLoadLogIDsNoLongerInSource.mapFileLoadLogID)

	raiserror('delete from [FMLRefLeavePeriodClassification]',0,1) with nowait

	delete
	from [FMLEmployeeEmploymentInfo]
	where mapJobID = @NewJobID
	and exists (select *
				from #FileLoadLogIDsNoLongerInSource
				where [FMLEmployeeEmploymentInfo].mapFileLoadLogID = #FileLoadLogIDsNoLongerInSource.mapFileLoadLogID)

	raiserror('delete from [FMLEmployeeEmploymentInfo]',0,1) with nowait

	delete
	from [FMLPolicyHolderReportGroup]
	where mapJobID = @NewJobID
	and exists (select *
				from #FileLoadLogIDsNoLongerInSource
				where [FMLPolicyHolderReportGroup].mapFileLoadLogID = #FileLoadLogIDsNoLongerInSource.mapFileLoadLogID)

	raiserror('delete from [FMLPolicyHolderReportGroup]',0,1) with nowait

	delete
	from [FMLRefLeavePeriodProtectionType]
	where mapJobID = @NewJobID
	and exists (select *
				from #FileLoadLogIDsNoLongerInSource
				where [FMLRefLeavePeriodProtectionType].mapFileLoadLogID = #FileLoadLogIDsNoLongerInSource.mapFileLoadLogID)

	raiserror('delete from [FMLRefLeavePeriodProtectionType]',0,1) with nowait

	delete
	from [FMLRefProtectionStatusReason]
	where mapJobID = @NewJobID
	and exists (select *
				from #FileLoadLogIDsNoLongerInSource
				where [FMLRefProtectionStatusReason].mapFileLoadLogID = #FileLoadLogIDsNoLongerInSource.mapFileLoadLogID)

	raiserror('delete from [FMLRefProtectionStatusReason]',0,1) with nowait

	delete
	from FMLEmployeeIndividual
	where mapJobID = @NewJobID
	and exists (select *
				from #FileLoadLogIDsNoLongerInSource
				where FMLEmployeeIndividual.mapFileLoadLogID = #FileLoadLogIDsNoLongerInSource.mapFileLoadLogID)

	raiserror('delete from FMLEmployeeIndividual',0,1) with nowait

	delete
	from [FMLRefReasonForLeave]
	where mapJobID = @NewJobID
	and exists (select *
				from #FileLoadLogIDsNoLongerInSource
				where [FMLRefReasonForLeave].mapFileLoadLogID = #FileLoadLogIDsNoLongerInSource.mapFileLoadLogID)

	raiserror('delete from [FMLRefReasonForLeave]',0,1) with nowait

	delete
	from [FMLActionHistory]
	where mapJobID = @NewJobID
	and exists (select *
				from #FileLoadLogIDsNoLongerInSource
				where [FMLActionHistory].mapFileLoadLogID = #FileLoadLogIDsNoLongerInSource.mapFileLoadLogID)

	raiserror('delete from [FMLActionHistory]',0,1) with nowait

	delete
	from [FMLEventSTDClaim]
	where mapJobID = @NewJobID
	and exists (select *
				from #FileLoadLogIDsNoLongerInSource
				where [FMLEventSTDClaim].mapFileLoadLogID = #FileLoadLogIDsNoLongerInSource.mapFileLoadLogID)

	raiserror('delete from [FMLEventSTDClaim]',0,1) with nowait

	delete
	from [FMLEventProtectionEligibility]
	where mapJobID = @NewJobID
	and exists (select *
				from #FileLoadLogIDsNoLongerInSource
				where [FMLEventProtectionEligibility].mapFileLoadLogID = #FileLoadLogIDsNoLongerInSource.mapFileLoadLogID)

	raiserror('delete from [FMLEventProtectionEligibility]',0,1) with nowait

	insert into dbo.ScrubbingPIIDetails
	select distinct @NewJobID,
		TaxPayerID,
		null,
		[dbo].FMLEmployeeIndividual.LastName,
		null,
		dbo.FMLEmployeeIndividual.FirstName,
		null,
		dbo.FMLEmployeeEmploymentInfo.EmployeeID,
		null,
		null,
		null
	from dbo.FMLEmployeeTaxPayer
		inner join #FileLoadLogIDsMissing
			on FMLEmployeeTaxPayer.mapFileLoadLogID = #FileLoadLogIDsMissing.mapFileLoadLogID
		inner join dbo.FMLEmployeeIndividual
			on [dbo].FMLEmployeeIndividual.PartyID = dbo.[FMLEmployeeTaxPayer].PartyID
				and [dbo].FMLEmployeeIndividual.EmployerPartyId = dbo.[FMLEmployeeTaxPayer].EmployerPartyId
				and dbo.FMLEmployeeIndividual.mapFileLoadLogID = dbo.FMLEmployeeTaxPayer.mapFileLoadLogID
				and [dbo].FMLEmployeeIndividual.mapJobID = @OldJobID
		inner join dbo.FMLEmployeeEmploymentInfo
			on dbo.FMLEmployeeEmploymentInfo.PartyID = [dbo].FMLEmployeeIndividual.PartyID
				and dbo.FMLEmployeeEmploymentInfo.EmployerPartyId = [dbo].FMLEmployeeIndividual.EmployerPartyId 
				and dbo.FMLEmployeeEmploymentInfo.mapFileLoadLogID = dbo.FMLEmployeeIndividual.mapFileLoadLogID 
				and [dbo].FMLEmployeeEmploymentInfo.mapJobID = @OldJobID
	where dbo.FMLEmployeeTaxPayer.mapjobid = @OldJobID	
	and not exists (select *
					from dbo.ScrubbingPIIDetails
					where dbo.ScrubbingPIIDetails.OriginalTaxPayerID = dbo.FMLEmployeeTaxPayer.TaxPayerID
						and dbo.ScrubbingPIIDetails.mapJobID = @NewJobID)
					
	raiserror('insert into dbo.ScrubbingPIIDetails',0,1) with nowait

	update dbo.ScrubbingPIIDetails
		set ScrubbedTaxPayerID = char(IdentityID / power(10,8) % 10 + 48) +
			char(IdentityID / power(10,7) % 10 + 48) +
			char(IdentityID / power(10,6) % 10 + 48) +
			char(IdentityID / power(10,5) % 10 + 48) +
			char(IdentityID / power(10,4) % 10 + 48) +
			char(IdentityID / power(10,3) % 10 + 48) +
			char(IdentityID / power(10,2) % 10 + 48) +
			char(IdentityID / 10 % 10 + 48) +
			char(IdentityID % 10 + 48),
		ScrubbedLastName = char(IdentityID / power(26,5) % 26 + 65) +
			char(IdentityID / power(26,4) % 26 + 65) +
			char(IdentityID / power(26,3) % 26 + 65) +
			char(IdentityID / power(26,2) % 26 + 65) +
			char(IdentityID / 26 % 26 + 65) +
			char(IdentityID % 26 + 65),
		ScrubbedFirstName = char(IdentityID / power(26,5) % 26 + 65) +
			char(IdentityID / power(26,4) % 26 + 65) +
			char(IdentityID / power(26,3) % 26 + 65) +
			char(IdentityID / power(26,2) % 26 + 65) +
			char(IdentityID / 26 % 26 + 65) +
			char(IdentityID % 26 + 65),
		ScrubbedEmployeeID = IdentityID
	where mapJobID = @NewJobID
	and ScrubbedTaxPayerID is null

	update dbo.ScrubbingPIIDetails
	set ScrubbedLastName = dbo.mapJobDataConfig.Field3,
		ScrubbedFirstName = dbo.mapJobDataConfig.Field4,
		ScrubbedEmployeeID = dbo.mapJobDataConfig.Field2,
		ScrubbedWorkState = dbo.mapJobDataConfig.Field5
	from dbo.mapJobDataConfig
	where dbo.mapJobDataConfig.mapJobID = @NewJobID
	and dbo.mapJobDataConfig.mapJobDataConfigDetailID = @mapJobDataConfigDetailID
	and dbo.ScrubbingPIIDetails.OriginalEmployeeID = dbo.mapJobDataConfig.Field1

	raiserror('update into dbo.ScrubbingPIIDetails',0,1) with nowait

	INSERT INTO [dbo].[FMLEmployeeTaxPayer]
			   (
					 mapJobID,
					 mapFileLoadLogID,
					 mapLoadDate,
					 PartyID,
					 TaxPayerID,
					 TaxPayerIDType,
					 CreateDate,
					 UpdateDate,
					 mapJobRunDate,
					 EmployerPartyID
			   ) 
	select @NewJobID,
		FMLEmployeeTaxPayer.mapFileLoadLogID,
		[dbo].[FMLEmployeeTaxPayer].mapLoadDate,
		[dbo].[FMLEmployeeTaxPayer].PartyID,
		dbo.ScrubbingPIIDetails.ScrubbedTaxPayerID,
		TaxPayerIDType,
		[dbo].[FMLEmployeeTaxPayer].CreateDate,
		[dbo].[FMLEmployeeTaxPayer].UpdateDate,
		[dbo].[FMLEmployeeTaxPayer].mapJobRunDate,
		[dbo].[FMLEmployeeTaxPayer].EmployerPartyID
	from [dbo].[FMLEmployeeTaxPayer]
		inner join dbo.FMLEmployeeIndividual
			on [dbo].FMLEmployeeIndividual.PartyID = dbo.[FMLEmployeeTaxPayer].PartyID
				and [dbo].FMLEmployeeIndividual.EmployerPartyId = dbo.[FMLEmployeeTaxPayer].EmployerPartyId
				and dbo.FMLEmployeeIndividual.mapFileLoadLogID = dbo.FMLEmployeeTaxPayer.mapFileLoadLogID
				and [dbo].FMLEmployeeIndividual.mapJobID = @OldJobID
		inner join dbo.FMLEmployeeEmploymentInfo
			on dbo.FMLEmployeeEmploymentInfo.PartyID = [dbo].FMLEmployeeIndividual.PartyID
				and dbo.FMLEmployeeEmploymentInfo.EmployerPartyId = [dbo].FMLEmployeeIndividual.EmployerPartyId 
				and dbo.FMLEmployeeEmploymentInfo.mapFileLoadLogID = dbo.FMLEmployeeIndividual.mapFileLoadLogID 
				and [dbo].FMLEmployeeEmploymentInfo.mapJobID = @OldJobID
		inner join dbo.ScrubbingPIIDetails
			on [dbo].[FMLEmployeeTaxPayer].TaxPayerID = dbo.ScrubbingPIIDetails.OriginalTaxPayerID
				and dbo.FMLEmployeeIndividual.LastName = dbo.ScrubbingPIIDetails.OriginalLastName
				and dbo.FMLEmployeeEmploymentInfo.EmployeeID = dbo.ScrubbingPIIDetails.OriginalEmployeeID
				and [dbo].ScrubbingPIIDetails.mapJobID = @NewJobID
		inner join #FileLoadLogIDsMissing
			on FMLEmployeeTaxPayer.mapFileLoadLogID = #FileLoadLogIDsMissing.mapFileLoadLogID
	where [dbo].[FMLEmployeeTaxPayer].mapjobid = @OldJobID

	raiserror('INSERT INTO [dbo].[FMLEmployeeTaxPayer]',0,1) with nowait

	insert into dbo.ScrubbingFMLEventIDs
	select distinct @NewJobID,
		EventID
	from [dbo].[FMLEvent]
		inner join #FileLoadLogIDsMissing
			on FMLEvent.mapFileLoadLogID = #FileLoadLogIDsMissing.mapFileLoadLogID
	where [dbo].FMLEvent.mapJobid = @OldJobID
	and not exists (select *
					from dbo.ScrubbingFMLEventIDs
					where dbo.ScrubbingFMLEventIDs.mapJobID = @NewJobID
					and [dbo].FMLEvent.EventID = dbo.ScrubbingFMLEventIDs.FMLEvent_EventID)

	raiserror('insert into dbo.ScrubbingFMLEventIDs',0,1) with nowait


	INSERT INTO [dbo].[FMLEvent]
			   ([mapJobID]
			   ,[mapFileLoadLogID]
			   ,[mapLoadDate]
			   ,[mapJobRunDate]
			   ,[FMLEmployee_PartyID]
			   ,[EventID]
			   ,[BeginDate]
			   ,[EndDate]
			   ,[ProjectedEndDate]
			   ,[RequestDate]
			   ,[LastWorkDate]
			   ,[RTWDate]
			   ,[RTWDateTypeCode]
			   ,[HoursLast12MonthsQuantity]
			   ,[OpenLeaveIndicatorCode]
			   ,[ClosedReasonCode]
			   ,[EmployerApprovedLeaveIndicatorCode]
			   ,[ChronicConditionIndicatorCode]
			   ,[SicknessAccidentIndicatorCode]
			   ,[STDNotificationDate]
			   ,[FMLRefReasonForLeave_ID]
			   ,[FMLRefReasonForLeaveDescription_ID]
			   ,[ServiceAgreementID]
			   ,[IntakeCompleteTimestamp]
			   ,[LeaveApproverName]
			   ,[LeaveInitiatorName]
			   ,[CreateDate]
			   ,[UpdateDate]
			   ,[CreateUserID]
			   ,[UpdateUserID]
			   ,[EmployerPartyID]
			   ,[HistoricIndicatorCode])
	select @NewJobID
			   ,[dbo].[FMLEvent].[mapFileLoadLogID]
			   ,[mapLoadDate]
			   ,[mapJobRunDate]
			   ,[FMLEmployee_PartyID]
			   ,dbo.ScrubbingFMLEventIDs.IdentityID
			   ,[BeginDate]
			   ,[EndDate]
			   ,[ProjectedEndDate]
			   ,[RequestDate]
			   ,[LastWorkDate]
			   ,[RTWDate]
			   ,[RTWDateTypeCode]
			   ,[HoursLast12MonthsQuantity]
			   ,[OpenLeaveIndicatorCode]
			   ,[ClosedReasonCode]
			   ,[EmployerApprovedLeaveIndicatorCode]
			   ,[ChronicConditionIndicatorCode]
			   ,[SicknessAccidentIndicatorCode]
			   ,[STDNotificationDate]
			   ,[FMLRefReasonForLeave_ID]
			   ,[FMLRefReasonForLeaveDescription_ID]
			   ,[ServiceAgreementID]
			   ,[IntakeCompleteTimestamp]
			   ,[LeaveApproverName]
			   ,[LeaveInitiatorName]
			   ,[CreateDate]
			   ,[UpdateDate]
			   ,[CreateUserID]
			   ,[UpdateUserID]
			   ,[EmployerPartyID]
			   ,[HistoricIndicatorCode]
	from [dbo].[FMLEvent]
		inner join dbo.ScrubbingFMLEventIDs
			on [dbo].[FMLEvent].EventID = dbo.ScrubbingFMLEventIDs.FMLEvent_EventID
				and [dbo].ScrubbingFMLEventIDs.mapJobID = @NewJobID
		inner join #FileLoadLogIDsMissing
			on FMLEvent.mapFileLoadLogID = #FileLoadLogIDsMissing.mapFileLoadLogID
	where [dbo].[FMLEvent].mapJobID = @OldJobID

	raiserror('INSERT INTO [dbo].[FMLEvent]',0,1) with nowait

	INSERT INTO [dbo].[FMLEventLeavePeriod]
			   ([mapJobID]
			   ,[mapFileLoadLogID]
			   ,[mapLoadDate]
			   ,[PeriodID]
			   ,[PhaseID]
			   ,[FMLRefLeavePeriodClassification_ClassificationID]
			   ,[WorkScheduleID]
			   ,[FMLEvent_EventID]
			   ,[BeginDate]
			   ,[EndDate]
			   ,[RequestDate]
			   ,[PeriodTypeCode]
			   ,[CancelledIndicatorCode]
			   ,[HoursPerWeekScheduledOffQuantity]
			   ,[CreateDate]
			   ,[UpdateDate]
			   ,[mapJobRunDate]
			   ,[EmployerPartyID])
	select @NewJobID
			   ,dbo.[FMLEventLeavePeriod].[mapFileLoadLogID]
			   ,[mapLoadDate]
			   ,[PeriodID]
			   ,[PhaseID]
			   ,[FMLRefLeavePeriodClassification_ClassificationID]
			   ,[WorkScheduleID]
			   ,dbo.ScrubbingFMLEventIDs.IdentityID
			   ,[BeginDate]
			   ,[EndDate]
			   ,[RequestDate]
			   ,[PeriodTypeCode]
			   ,[CancelledIndicatorCode]
			   ,[HoursPerWeekScheduledOffQuantity]
			   ,[CreateDate]
			   ,[UpdateDate]
			   ,[mapJobRunDate]
			   ,[EmployerPartyID]
	from dbo.[FMLEventLeavePeriod]
		inner join dbo.ScrubbingFMLEventIDs
			on [dbo].[FMLEventLeavePeriod].[FMLEvent_EventID] = dbo.ScrubbingFMLEventIDs.FMLEvent_EventID
				and [dbo].ScrubbingFMLEventIDs.mapJobID = @NewJobID
		inner join #FileLoadLogIDsMissing
			on [FMLEventLeavePeriod].mapFileLoadLogID = #FileLoadLogIDsMissing.mapFileLoadLogID
	where dbo.[FMLEventLeavePeriod].mapJobID = @OldJobID

	raiserror('INSERT INTO [dbo].[FMLEventLeavePeriod]',0,1) with nowait


	INSERT INTO [dbo].[FMLEventLeavePeriodProtectionStatus]
			   ([mapJobID]
			   ,[mapFileLoadLogID]
			   ,[mapLoadDate]
			   ,[FMLEvent_EventID]
			   ,[FMLEventLeavePeriod_PeriodID]
			   ,[ProtectionTypeID]
			   ,[ProtectionStatusID]
			   ,[ProtectionStatusDescription]
			   ,[FLMRefProtectionStatusReason_ID]
			   ,[DaysProtectionAvailable]
			   ,[HoursProtectionAvailable]
			   ,[MinutesProtectionAvailable]
			   ,[WeeksProtectionAvailable]
			   ,[DaysProtectionTaken]
			   ,[HoursProtectionTaken]
			   ,[MinutesProtectionTaken]
			   ,[WeeksProtectionTaken]
			   ,[CreateDate]
			   ,[UpdateDate]
			   ,[mapJobRunDate]
			   ,[EmployerPartyID])
	SELECT @NewJobID
		  ,dbo.[FMLEventLeavePeriodProtectionStatus].[mapFileLoadLogID]
		  ,[mapLoadDate]
		  ,dbo.ScrubbingFMLEventIDs.IdentityID
		  ,[FMLEventLeavePeriod_PeriodID]
		  ,[ProtectionTypeID]
		  ,[ProtectionStatusID]
		  ,[ProtectionStatusDescription]
		  ,[FLMRefProtectionStatusReason_ID]
		  ,[DaysProtectionAvailable]
		  ,[HoursProtectionAvailable]
		  ,[MinutesProtectionAvailable]
		  ,[WeeksProtectionAvailable]
		  ,[DaysProtectionTaken]
		  ,[HoursProtectionTaken]
		  ,[MinutesProtectionTaken]
		  ,[WeeksProtectionTaken]
		  ,[CreateDate]
		  ,[UpdateDate]
		  ,[mapJobRunDate]
		  ,[EmployerPartyID]
	  FROM [dbo].[FMLEventLeavePeriodProtectionStatus]
		inner join dbo.ScrubbingFMLEventIDs
			on [dbo].[FMLEventLeavePeriodProtectionStatus].[FMLEvent_EventID] = dbo.ScrubbingFMLEventIDs.FMLEvent_EventID
				and [dbo].ScrubbingFMLEventIDs.mapJobID = @NewJobID
		inner join #FileLoadLogIDsMissing
			on [FMLEventLeavePeriodProtectionStatus].mapFileLoadLogID = #FileLoadLogIDsMissing.mapFileLoadLogID
	where dbo.[FMLEventLeavePeriodProtectionStatus].mapJobID = @OldJobID

	raiserror('INSERT INTO [dbo].[FMLEventLeavePeriodProtectionStatus]',0,1) with nowait

	INSERT INTO [dbo].[FMLRefLeavePeriodClassification]
			   ([mapJobID]
			   ,[mapFileLoadLogID]
			   ,[mapLoadDate]
			   ,[EmployerPartyID]
			   ,[mapJobRunDate]
			   ,[ClassificationID]
			   ,[ShortDescription]
			   ,[LongDescription]
			   ,[FMLACoverageIndicatorCode]
			   ,[OtherCoverageIndicatorCode]
			   ,[STDCoverageIndicatorCode]
			   ,[StatusProtectionsIndicatorCode]
			   ,[WorkersCompensationIndicatorCode]
			   ,[MaintainedByMethodCode]
			   ,[ActiveIndicatorCode]
			   ,[CreateRecordUserId]
			   ,[UpdateRecordUserId]
			   ,[CreateDate]
			   ,[UpdateDate])

	SELECT @NewJobID
		  ,[dbo].[FMLRefLeavePeriodClassification].[mapFileLoadLogID]
		  ,[mapLoadDate]
		  ,[EmployerPartyID]
		  ,[mapJobRunDate]
		  ,[ClassificationID]
		  ,[ShortDescription]
		  ,[LongDescription]
		  ,[FMLACoverageIndicatorCode]
		  ,[OtherCoverageIndicatorCode]
		  ,[STDCoverageIndicatorCode]
		  ,[StatusProtectionsIndicatorCode]
		  ,[WorkersCompensationIndicatorCode]
		  ,[MaintainedByMethodCode]
		  ,[ActiveIndicatorCode]
		  ,[CreateRecordUserId]
		  ,[UpdateRecordUserId]
		  ,[CreateDate]
		  ,[UpdateDate]
	  FROM [dbo].[FMLRefLeavePeriodClassification]
		inner join #FileLoadLogIDsMissing
			on [FMLRefLeavePeriodClassification].mapFileLoadLogID = #FileLoadLogIDsMissing.mapFileLoadLogID
	where dbo.[FMLRefLeavePeriodClassification].mapJobID = @OldJobID

	raiserror('INSERT INTO [dbo].[FMLRefLeavePeriodClassification]',0,1) with nowait

	INSERT INTO [dbo].[FMLEmployeeEmploymentInfo]
			   ([mapJobID]
			   ,[mapFileLoadLogID]
			   ,[mapLoadDate]
			   ,[PartyID]
			   ,[PartyIDLocationCode]
			   ,[EmployeeID]
			   ,[JobTitle]
			   ,[OriginalHireDate]
			   ,[HireDate]
			   ,[STDCoverageBeginDate]
			   ,[EconomicHardshipIndicatorCode]
			   ,[SpouseEmployedBySameEmployerIndicator]
			   ,[KeyEmployeeIndicator]
			   ,[ReportGroupId]
			   ,[EarningsTypeCode]
			   ,[WeekEarningsAmount]
			   ,[CreateDate]
			   ,[UpdateDate]
			   ,[mapJobRunDate]
			   ,[EmployerPartyID])
	SELECT @NewJobID
		  ,[dbo].[FMLEmployeeEmploymentInfo].[mapFileLoadLogID]
		  ,[dbo].[FMLEmployeeEmploymentInfo].[mapLoadDate]
		  ,[dbo].[FMLEmployeeEmploymentInfo].[PartyID]
		  ,[PartyIDLocationCode]
		  ,dbo.ScrubbingPIIDetails.ScrubbedEmployeeID
		  ,[JobTitle]
		  ,[OriginalHireDate]
		  ,[HireDate]
		  ,[STDCoverageBeginDate]
		  ,[EconomicHardshipIndicatorCode]
		  ,[SpouseEmployedBySameEmployerIndicator]
		  ,[KeyEmployeeIndicator]
		  ,[ReportGroupId]
		  ,[EarningsTypeCode]
		  ,[WeekEarningsAmount]
		  ,[dbo].[FMLEmployeeEmploymentInfo].[CreateDate]
		  ,[dbo].[FMLEmployeeEmploymentInfo].[UpdateDate]
		  ,[dbo].[FMLEmployeeEmploymentInfo].[mapJobRunDate]
		  ,[dbo].[FMLEmployeeEmploymentInfo].[EmployerPartyID]
	  FROM [dbo].[FMLEmployeeEmploymentInfo]
		inner join dbo.FMLEmployeeIndividual
			on [dbo].FMLEmployeeIndividual.PartyID = dbo.[FMLEmployeeEmploymentInfo].PartyID
				and [dbo].FMLEmployeeIndividual.EmployerPartyId = dbo.[FMLEmployeeEmploymentInfo].EmployerPartyId
				and dbo.FMLEmployeeIndividual.mapFileLoadLogID = dbo.[FMLEmployeeEmploymentInfo].mapFileLoadLogID
				and [dbo].FMLEmployeeIndividual.mapJobID = @OldJobID
		inner join dbo.[FMLEmployeeTaxPayer]
			on [dbo].FMLEmployeeIndividual.PartyID = dbo.[FMLEmployeeTaxPayer].PartyID
				and [dbo].FMLEmployeeIndividual.EmployerPartyId = dbo.[FMLEmployeeTaxPayer].EmployerPartyId
				and dbo.FMLEmployeeIndividual.mapFileLoadLogID = dbo.FMLEmployeeTaxPayer.mapFileLoadLogID
				and [dbo].FMLEmployeeIndividual.mapJobID = @OldJobID
		inner join dbo.ScrubbingPIIDetails
			on [dbo].[FMLEmployeeTaxPayer].TaxPayerID = dbo.ScrubbingPIIDetails.OriginalTaxPayerID
				and dbo.FMLEmployeeIndividual.LastName = dbo.ScrubbingPIIDetails.OriginalLastName
				and dbo.FMLEmployeeEmploymentInfo.EmployeeID = dbo.ScrubbingPIIDetails.OriginalEmployeeID
				and [dbo].ScrubbingPIIDetails.mapJobID = @NewJobID
		inner join #FileLoadLogIDsMissing
			on [FMLEmployeeEmploymentInfo].mapFileLoadLogID = #FileLoadLogIDsMissing.mapFileLoadLogID
	where dbo.[FMLEmployeeEmploymentInfo].mapJobID = @OldJobID

	raiserror('INSERT INTO [dbo].[FMLEmployeeEmploymentInfo]',0,1) with nowait


	INSERT INTO [dbo].[FMLPolicyHolderReportGroup]
			   ([mapJobID]
			   ,[mapFileLoadLogID]
			   ,[mapLoadDate]
			   ,[mapJobRunDate]
			   ,[PartyID]
			   ,[ReportGroupId]
			   ,[BeginDate]
			   ,[EndDate]
			   ,[LongName]
			   ,[ShortName]
			   ,[CreateDate]
			   ,[UpdateDate]
			   ,[EmployerPartyID])
	SELECT @NewJobID
		  ,[dbo].[FMLPolicyHolderReportGroup].[mapFileLoadLogID]
		  ,[mapLoadDate]
		  ,[mapJobRunDate]
		  ,[PartyID]
		  ,[ReportGroupId]
		  ,[BeginDate]
		  ,[EndDate]
		  ,[LongName]
		  ,[ShortName]
		  ,[CreateDate]
		  ,[UpdateDate]
		  ,[EmployerPartyID]
	  FROM [dbo].[FMLPolicyHolderReportGroup]
		inner join #FileLoadLogIDsMissing
			on [FMLPolicyHolderReportGroup].mapFileLoadLogID = #FileLoadLogIDsMissing.mapFileLoadLogID
	where dbo.[FMLPolicyHolderReportGroup].mapJobID = @OldJobID

	raiserror('INSERT INTO [dbo].[FMLPolicyHolderReportGroup]',0,1) with nowait

	INSERT INTO [dbo].[FMLRefLeavePeriodProtectionType]
			   ([mapJobID]
			   ,[mapFileLoadLogID]
			   ,[mapLoadDate]
			   ,[EmployerPartyID]
			   ,[mapJobRunDate]
			   ,[ProtectionTypeID]
			   ,[PartyId]
			   ,[SituationId]
			   ,[FMLAConcurrentIndicatorCode]
			   ,[SecondaryJurisdictionCode]
			   ,[EntitlementModeCode]
			   ,[FrequencyModeCode]
			   ,[ProtectionJurisdictionTypeCode]
			   ,[EntitlementDaysQuantity]
			   ,[ProtectionEntitlementFrequencyQuantity]
			   ,[ShortDescription]
			   ,[LongDescription]
			   ,[Comment]
			   ,[ActiveIndicatorCode]
			   ,[CreateRecordUserId]
			   ,[UpdateRecordUserId]
			   ,[CreateDate]
			   ,[UpdateDate])
	SELECT @NewJobID
		  ,[dbo].[FMLRefLeavePeriodProtectionType].[mapFileLoadLogID]
		  ,[mapLoadDate]
		  ,[EmployerPartyID]
		  ,[mapJobRunDate]
		  ,[ProtectionTypeID]
		  ,[PartyId]
		  ,[SituationId]
		  ,[FMLAConcurrentIndicatorCode]
		  ,[SecondaryJurisdictionCode]
		  ,[EntitlementModeCode]
		  ,[FrequencyModeCode]
		  ,[ProtectionJurisdictionTypeCode]
		  ,[EntitlementDaysQuantity]
		  ,[ProtectionEntitlementFrequencyQuantity]
		  ,[ShortDescription]
		  ,[LongDescription]
		  ,[Comment]
		  ,[ActiveIndicatorCode]
		  ,[CreateRecordUserId]
		  ,[UpdateRecordUserId]
		  ,[CreateDate]
		  ,[UpdateDate]
	  FROM [dbo].[FMLRefLeavePeriodProtectionType]
		inner join #FileLoadLogIDsMissing
			on [FMLRefLeavePeriodProtectionType].mapFileLoadLogID = #FileLoadLogIDsMissing.mapFileLoadLogID
	where dbo.[FMLRefLeavePeriodProtectionType].mapJobID = @OldJobID

	raiserror('INSERT INTO [dbo].[FMLRefLeavePeriodProtectionType]',0,1) with nowait

	INSERT INTO [dbo].[FMLRefProtectionStatusReason]
			   ([mapJobID]
			   ,[mapFileLoadLogID]
			   ,[mapLoadDate]
			   ,[ID]
			   ,[StatusID]
			   ,[ShortDescription]
			   ,[LongDescription]
			   ,[CreateDate]
			   ,[UpdateDate]
			   ,[mapJobRunDate]
			   ,[EmployerPartyID])
	SELECT @NewJobID
		  ,[dbo].[FMLRefProtectionStatusReason].[mapFileLoadLogID]
		  ,[mapLoadDate]
		  ,[ID]
		  ,[StatusID]
		  ,[ShortDescription]
		  ,[LongDescription]
		  ,[CreateDate]
		  ,[UpdateDate]
		  ,[mapJobRunDate]
		  ,[EmployerPartyID]
	  FROM [dbo].[FMLRefProtectionStatusReason]
		inner join #FileLoadLogIDsMissing
			on [FMLRefProtectionStatusReason].mapFileLoadLogID = #FileLoadLogIDsMissing.mapFileLoadLogID
	where dbo.[FMLRefProtectionStatusReason].mapJobID = @OldJobID

	raiserror('INSERT INTO [dbo].[FMLRefProtectionStatusReason]',0,1) with nowait

	insert into dbo.FMLEmployeeIndividual (
				[mapJobID]
			   ,[mapFileLoadLogID]
			   ,[mapLoadDate]
			   ,[PartyID]
			   ,[EmployerPartyId]
			   ,[Prefix]
			   ,[Suffix]
			   ,[LastName]
			   ,[FirstName]
			   ,[MiddleName]
			   ,[Gender]
			   ,[DateOfBirth]
			   ,[MaritalStatus]
			   ,[CreateDate]
			   ,[UpdateDate]
			   ,[mapJobRunDate]
				  )
	select @NewJobID,
		FMLEmployeeIndividual.[mapFileLoadLogID]
			,dbo.FMLEmployeeIndividual.[mapLoadDate]
			,dbo.FMLEmployeeIndividual.[PartyID]
			,dbo.FMLEmployeeIndividual.[EmployerPartyId]
			,[Prefix]
			,[Suffix]
			,dbo.ScrubbingPIIDetails.ScrubbedLastName
			,dbo.ScrubbingPIIDetails.ScrubbedFirstName
			,[MiddleName]
			,[Gender]
			,[DateOfBirth]
			,[MaritalStatus]
			,dbo.FMLEmployeeIndividual.[CreateDate]
			,dbo.FMLEmployeeIndividual.[UpdateDate]
			,dbo.FMLEmployeeIndividual.[mapJobRunDate]
	from dbo.FMLEmployeeIndividual
		inner join dbo.FMLEmployeeTaxPayer
			on dbo.FMLEmployeeIndividual.EmployerPartyId = dbo.FMLEmployeeTaxPayer.EmployerPartyID
				and dbo.FMLEmployeeIndividual.PartyID = dbo.FMLEmployeeTaxPayer.PartyID
				and dbo.FMLEmployeeIndividual.mapFileLoadLogID = dbo.FMLEmployeeTaxPayer.mapFileLoadLogID
				and dbo.FMLEmployeeTaxPayer.mapJobID = @OldJobID
		inner join dbo.FMLEmployeeEmploymentInfo
			on dbo.FMLEmployeeEmploymentInfo.PartyID = [dbo].FMLEmployeeIndividual.PartyID
				and dbo.FMLEmployeeEmploymentInfo.EmployerPartyId = [dbo].FMLEmployeeIndividual.EmployerPartyId 
				and dbo.FMLEmployeeEmploymentInfo.mapFileLoadLogID = dbo.FMLEmployeeIndividual.mapFileLoadLogID 
				and [dbo].FMLEmployeeEmploymentInfo.mapJobID = @OldJobID
		inner join dbo.ScrubbingPIIDetails
			on [dbo].ScrubbingPIIDetails.OriginalTaxPayerID = dbo.FMLEmployeeTaxPayer.TaxPayerID
				and [dbo].ScrubbingPIIDetails.OriginalLastName = dbo.FMLEmployeeIndividual.LastName
				and dbo.FMLEmployeeEmploymentInfo.EmployeeID = dbo.ScrubbingPIIDetails.OriginalEmployeeID
				and [dbo].ScrubbingPIIDetails.mapJobID = @NewJobID
		inner join #FileLoadLogIDsMissing
			on FMLEmployeeIndividual.mapFileLoadLogID = #FileLoadLogIDsMissing.mapFileLoadLogID
	where dbo.FMLEmployeeIndividual.mapJobID = @OldJobID

	raiserror('insert into dbo.FMLEmployeeIndividual',0,1) with nowait

	INSERT INTO [dbo].[FMLRefReasonForLeave] (
				  [mapJobID],
				  [mapFileLoadLogID],
				  [mapLoadDate],
				  [ID],
				  [CategoryID],
				  [CategoryDescription],
				  [ShortDescription],
				  [LongDescription],
				  [ReportDescription],
				  [LeavePhaseRequired],
				  [CreateDate],
				  [UpdateDate],
				  [mapJobRunDate],
				  [EmployerPartyID]
				  )
	select @NewJobID,
				  FMLRefReasonForLeave.mapFileLoadLogID,
				  [mapLoadDate],
				  [ID],
				  [CategoryID],
				  [CategoryDescription],
				  [ShortDescription],
				  [LongDescription],
				  [ReportDescription],
				  [LeavePhaseRequired],
				  [CreateDate],
				  [UpdateDate],
				  [mapJobRunDate],
				  [EmployerPartyID]
	from [dbo].[FMLRefReasonForLeave]
		inner join #FileLoadLogIDsMissing
			on FMLRefReasonForLeave.mapFileLoadLogID = #FileLoadLogIDsMissing.mapFileLoadLogID
	where [dbo].[FMLRefReasonForLeave].mapjobid = @OldJobID

	raiserror('INSERT INTO [dbo].[FMLRefReasonForLeave]',0,1) with nowait

	INSERT INTO [dbo].[FMLActionHistory]
			   (
					mapJobID,
					  mapFileLoadLogID,
					  mapLoadDate,
					  ActionID,
					  LeaveActionID,
					  FMLEvent_EventID,
					  FMLEventPeriod_PeriodID,
					  MediaID,
					  UserID,
					  EffectiveDate,    
					  GeneratedMethodCode,
					  CreateDate,
					  UpdateDate, 
					  mapJobRunDate,
					  EmployerPartyID
			   )
	select @NewJobID,
					  FMLActionHistory.mapFileLoadLogID,
					  mapLoadDate,
					  ActionID,
					  LeaveActionID,
					  dbo.ScrubbingFMLEventIDs.IdentityID,
					  FMLEventPeriod_PeriodID,
					  MediaID,
					  UserID,
					  EffectiveDate,    
					  GeneratedMethodCode,
					  CreateDate,
					  UpdateDate, 
					  mapJobRunDate,
					  EmployerPartyID
	from [dbo].[FMLActionHistory]
		inner join #FileLoadLogIDsMissing
			on FMLActionHistory.mapFileLoadLogID = #FileLoadLogIDsMissing.mapFileLoadLogID
		inner join dbo.ScrubbingFMLEventIDs
			on dbo.ScrubbingFMLEventIDs.FMLEvent_EventID = dbo.FMLActionHistory.FMLEvent_EventID
	where [dbo].[FMLActionHistory].mapjobid = @OldJobID

	raiserror('INSERT INTO [dbo].[FMLActionHistory]',0,1) with nowait

	insert into dbo.ScrubbingClaimIDs
	select distinct @NewJobID,
		ClaimID
	from [dbo].basClaim
	where [dbo].basClaim.mapJobid = @OldJobID
	and not exists (select *
					from dbo.ScrubbingClaimIDs
					where dbo.ScrubbingClaimIDs.mapJobID = @NewJobID
					and [dbo].basClaim.ClaimID = dbo.ScrubbingClaimIDs.ClaimID)

	raiserror('insert into dbo.ScrubbingClaimIDs',0,1) with nowait



	INSERT INTO [dbo].[FMLEventSTDClaim]
			   ([mapJobID]
			   ,[mapFileLoadLogID]
			   ,[mapLoadDate]
			   ,[FMLEvent_EventID]
			   ,[ClaimID]
			   ,[ClaimSystemCode]
			   ,[CreateDate]
			   ,[UpdateDate]
			   ,[mapJobRunDate]
			   ,[EmployerPartyID])

	SELECT		@NewJobID
			   ,[dbo].[FMLEventSTDClaim].[mapFileLoadLogID]
			   ,[mapLoadDate]
			   ,ScrubbingFMLEventIDs.IdentityID
			   ,dbo.ScrubbingClaimIDs.IdentityID
			   ,[ClaimSystemCode]
			   ,[CreateDate]
			   ,[UpdateDate]
			   ,[mapJobRunDate]
			   ,[EmployerPartyID]

	FROM [dbo].[FMLEventSTDClaim]
		inner join dbo.ScrubbingFMLEventIDs
			on dbo.[FMLEventSTDClaim].FMLEvent_EventID = dbo.ScrubbingFMLEventIDs.FMLEvent_EventID
				and dbo.ScrubbingFMLEventIDs.mapJobID = @NewJobID
		inner join dbo.ScrubbingClaimIDs
			on dbo.[FMLEventSTDClaim].ClaimID = dbo.ScrubbingClaimIDs.ClaimID
				and dbo.ScrubbingClaimIDs.mapJobID = @NewJobID
		inner join #FileLoadLogIDsMissing
			on [FMLEventSTDClaim].mapFileLoadLogID = #FileLoadLogIDsMissing.mapFileLoadLogID

	where [dbo].[FMLEventSTDClaim].mapJobID = @OldJobID

	raiserror('INSERT INTO [dbo].[FMLEventSTDClaim]',0,1) with nowait

				
	INSERT INTO [dbo].[FMLEventProtectionEligibility]
			   ([mapJobID]
			   ,[mapFileLoadLogID]
			   ,[mapLoadDate]
			   ,[FMLEvent_EventID]
			   ,[EligibilityReasonCode]
			   ,[EligibilityReasonOtherText]
			   ,[EligibilityIndicatorCode]
			   ,[SituationID]
			   ,[ProtectionTypeID]
			   ,[CreateDate]
			   ,[UpdateDate]
			   ,[mapJobRunDate]
			   ,[EmployerPartyID])

	SELECT		@NewJobID
			   ,[dbo].[FMLEventProtectionEligibility].[mapFileLoadLogID]
			   ,[mapLoadDate]
			   ,ScrubbingFMLEventIDs.IdentityID
			   ,[EligibilityReasonCode]
			   ,[EligibilityReasonOtherText]
			   ,[EligibilityIndicatorCode]
			   ,[SituationID]
			   ,[ProtectionTypeID]
			   ,[CreateDate]
			   ,[UpdateDate]
			   ,[mapJobRunDate]
			   ,[EmployerPartyID]

	FROM [dbo].[FMLEventProtectionEligibility]
		inner join dbo.ScrubbingFMLEventIDs
			on		dbo.[FMLEventProtectionEligibility].FMLEvent_EventID = dbo.ScrubbingFMLEventIDs.FMLEvent_EventID
				and dbo.ScrubbingFMLEventIDs.mapJobID = @NewJobID
		inner join #FileLoadLogIDsMissing
			on [FMLEventProtectionEligibility].mapFileLoadLogID = #FileLoadLogIDsMissing.mapFileLoadLogID
	WHERE [dbo].[FMLEventProtectionEligibility].mapJobID = @OldJobID

	raiserror('INSERT INTO [dbo].[FMLEventProtectionEligibility]',0,1) with nowait


	INSERT INTO [dbo].[basClaim]
			   ([mapClientID]
			   ,[mapJobID]
			   ,[mapFileLoadLogID]
			   ,[ClaimID]
			   ,[BeginRowDate]
			   ,[EndRowDate]
			   ,[RowCreateDate]
			   ,[UserCreateID]
			   ,[UserUpdateID]
			   ,[ClaimantCustomerID]
			   ,[UserID]
			   ,[AdminAreaCode]
			   ,[UserGroupID]
			   ,[ClaimReceiveDate]
			   ,[EmployeeFormReceiveCode]
			   ,[EmployerFormReceiveCode]
			   ,[MedicalInformationReceiveCode]
			   ,[ClaimSourceSystemCode]
			   ,[SourceSystemClaimID]
			   ,[UPCEmployeePolicyCode]
			   ,[ClaimLitigation]
			   ,[ClaimEditCode]
			   ,[LastPaymentEndDate]
			   ,[ClaimFileLocationCode]
			   ,[ClaimConversionDate]
			   ,[LeadDayQuantity]
			   ,[RecurrentClaimFICAComponentCode]
			   ,[ClaimPhaseCode]
			   ,[CashFlowPlusIndicatorCode]
			   ,[BuyoutIndicatorCode]
			   ,[TakeoverClaimIndicatorCode]
			   ,[ClaimInformationCompleteDate]
			   ,[ClaimTypeCode]
			   ,[ClaimPaymentFrequencyCode]
			   ,[LifeClaimedAmount]
			   ,[ADDClaimantAmount]
			   ,[GroupUniversalLifeIndicatorCode]
			   ,[ReinsuranceIndicatorCode]
			   ,[ExtractDate]
			   ,[NavilinkIndicatorCode]
			   ,[InsuringEntityCode]
			   ,[CCPPlatformIndicatorCode])
	SELECT [mapClientID]
		  ,@NewJobID
		  ,[mapFileLoadLogID]
		  ,dbo.ScrubbingClaimIDs.IdentityID
		  ,[BeginRowDate]
		  ,[EndRowDate]
		  ,[RowCreateDate]
		  ,[UserCreateID]
		  ,[UserUpdateID]
		  ,[ClaimantCustomerID]
		  ,[UserID]
		  ,[AdminAreaCode]
		  ,[UserGroupID]
		  ,[ClaimReceiveDate]
		  ,[EmployeeFormReceiveCode]
		  ,[EmployerFormReceiveCode]
		  ,[MedicalInformationReceiveCode]
		  ,[ClaimSourceSystemCode]
		  ,[SourceSystemClaimID]
		  ,[UPCEmployeePolicyCode]
		  ,[ClaimLitigation]
		  ,[ClaimEditCode]
		  ,[LastPaymentEndDate]
		  ,[ClaimFileLocationCode]
		  ,[ClaimConversionDate]
		  ,[LeadDayQuantity]
		  ,[RecurrentClaimFICAComponentCode]
		  ,[ClaimPhaseCode]
		  ,[CashFlowPlusIndicatorCode]
		  ,[BuyoutIndicatorCode]
		  ,[TakeoverClaimIndicatorCode]
		  ,[ClaimInformationCompleteDate]
		  ,[ClaimTypeCode]
		  ,[ClaimPaymentFrequencyCode]
		  ,[LifeClaimedAmount]
		  ,[ADDClaimantAmount]
		  ,[GroupUniversalLifeIndicatorCode]
		  ,[ReinsuranceIndicatorCode]
		  ,[ExtractDate]
		  ,[NavilinkIndicatorCode]
		  ,[InsuringEntityCode]
		  ,[CCPPlatformIndicatorCode]
	  FROM [dbo].[basClaim]
		inner join dbo.ScrubbingClaimIDs
			on dbo.ScrubbingClaimIDs.ClaimID = dbo.[basClaim].ClaimID
				and dbo.ScrubbingClaimIDs.mapJobID = @NewJobID
	where [dbo].[basClaim].mapJobID = @OldJobID
	and not exists (select *
					from dbo.[basClaim]
					where dbo.[basClaim].mapJobID = @NewJobID
					and [dbo].basClaim.ClaimID = dbo.ScrubbingClaimIDs.IdentityID)

	raiserror('INSERT INTO [dbo].[basClaim]',0,1) with nowait

	INSERT INTO [dbo].[basIndividual]
			   ([mapClientID]
			   ,[mapJobID]
			   ,[mapFileLoadLogID]
			   ,[CustomerID]
			   ,[BeginRowDate]
			   ,[EndRowDate]
			   ,[RowCreateDate]
			   ,[UserCreateRecord]
			   ,[UserUpdateRecord]
			   ,[GenderCode]
			   ,[PrimaryLanguageCode]
			   ,[PrimaryLanguageModifierCode]
			   ,[ForeignNationalCode]
			   ,[BirthDate]
			   ,[DeathDate]
			   ,[JurisdictionMajorityAgeDate]
			   ,[EducationLevelCode]
			   ,[ExtractDate])
	SELECT [mapClientID]
		  ,@NewJobID
		  ,[mapFileLoadLogID]
		  ,[CustomerID]
		  ,[BeginRowDate]
		  ,[EndRowDate]
		  ,[RowCreateDate]
		  ,[UserCreateRecord]
		  ,[UserUpdateRecord]
		  ,[GenderCode]
		  ,[PrimaryLanguageCode]
		  ,[PrimaryLanguageModifierCode]
		  ,[ForeignNationalCode]
		  ,[BirthDate]
		  ,[DeathDate]
		  ,[JurisdictionMajorityAgeDate]
		  ,[EducationLevelCode]
		  ,[ExtractDate]
	  FROM [dbo].[basIndividual]
	where mapJobID = @OldJobID
	and not exists (select *
					from dbo.[basIndividual] i2
					where i2.mapJobID = @NewJobID
					and dbo.basIndividual.mapFileLoadLogID = i2.mapFileLoadLogID
					)

	raiserror('INSERT INTO [dbo].[basIndividual]',0,1) with nowait

	INSERT INTO [dbo].[basClaimantInfo]
			   ([mapClientID]
			   ,[mapJobID]
			   ,[mapFileLoadLogID]
			   ,[ClaimID]
			   ,[BeginRowDate]
			   ,[EndRowDate]
			   ,[UserCreateID]
			   ,[ClaimantCustomerID]
			   ,[ClaimantInsuredRelationshipTypeCode]
			   ,[DisabilityEventCode]
			   ,[OccupationRelatedCode]
			   ,[PrimaryDiagnosisCode]
			   ,[SecondaryDiagnosisCode]
			   ,[DisabilityBeginDate]
			   ,[ClaimResolutionExpectedDate]
			   ,[FirstTreatmentDate]
			   ,[FirstHospitalizationBeginDate]
			   ,[ActualMaternityDeliveryDate]
			   ,[DisabilityCertifyEndDate]
			   ,[BASOccupationCode]
			   ,[JobTitleText]
			   ,[WorkLevelCode]
			   ,[ParttimeRTWDate]
			   ,[LastWorkDate]
			   ,[FulltimeRTWDate]
			   ,[LossDate]
			   ,[EventCauseCode]
			   ,[CatastrophicEventCode]
			   ,[StudentIndicatorCode]
			   ,[HandicappedIndicatorCode]
			   ,[ExtractDate])
	SELECT [mapClientID]
		  ,@NewJobID
		  ,[mapFileLoadLogID]
		  ,dbo.ScrubbingClaimIDs.IdentityID
		  ,[BeginRowDate]
		  ,[EndRowDate]
		  ,[UserCreateID]
		  ,[ClaimantCustomerID]
		  ,[ClaimantInsuredRelationshipTypeCode]
		  ,[DisabilityEventCode]
		  ,[OccupationRelatedCode]
		  ,[PrimaryDiagnosisCode]
		  ,[SecondaryDiagnosisCode]
		  ,[DisabilityBeginDate]
		  ,[ClaimResolutionExpectedDate]
		  ,[FirstTreatmentDate]
		  ,[FirstHospitalizationBeginDate]
		  ,[ActualMaternityDeliveryDate]
		  ,[DisabilityCertifyEndDate]
		  ,[BASOccupationCode]
		  ,[JobTitleText]
		  ,[WorkLevelCode]
		  ,[ParttimeRTWDate]
		  ,[LastWorkDate]
		  ,[FulltimeRTWDate]
		  ,[LossDate]
		  ,[EventCauseCode]
		  ,[CatastrophicEventCode]
		  ,[StudentIndicatorCode]
		  ,[HandicappedIndicatorCode]
		  ,[ExtractDate]
	  FROM [dbo].[basClaimantInfo]
		inner join dbo.ScrubbingClaimIDs
			on dbo.ScrubbingClaimIDs.ClaimID = dbo.[basClaimantInfo].ClaimID
				and dbo.ScrubbingClaimIDs.mapJobID = @NewJobID
	where [dbo].[basClaimantInfo].mapJobID = @OldJobID
	and not exists (select *
					from dbo.[basClaimantInfo]
					where dbo.[basClaimantInfo].mapJobID = @NewJobID
					and [dbo].[basClaimantInfo].ClaimID = dbo.ScrubbingClaimIDs.IdentityID)

	raiserror('INSERT INTO [dbo].[basClaimantInfo]',0,1) with nowait

	INSERT INTO [dbo].[basClaimPayment]
			   ([mapClientID]
			   ,[mapJobID]
			   ,[mapFileLoadLogID]
			   ,[ClaimID]
			   ,[ClaimPaymentID]
			   ,[BeginRowDate]
			   ,[EndRowDate]
			   ,[ClaimPaymentRecordCreateTimestamp]
			   ,[ServiceTypeCode]
			   ,[PaymentTypeCode]
			   ,[PaymentScheduleUserID]
			   ,[ApproverUserID]
			   ,[CompanyFundCode]
			   ,[CompanyFundBankID]
			   ,[CompanyFundBankSequenceID]
			   ,[ClaimPaymentTransmissionMethodCode]
			   ,[DirectDepositCode]
			   ,[ClaimPaymentAmount]
			   ,[PayeeCustomerID]
			   ,[PayeeInternalSequenceID]
			   ,[RoutingMethodCode]
			   ,[ReissueCode]
			   ,[PaymentPeriodBeginDate]
			   ,[PaymentPeriodEndDate]
			   ,[ClaimPaymentDisplayID]
			   ,[PolicyFICAMatchIndicatorCode]
			   ,[AlternateFundingTypeCode]
			   ,[CheckDate]
			   ,[ExtractDate])
	SELECT [mapClientID]
		  ,@NewJobID
		  ,[mapFileLoadLogID]
		  ,dbo.ScrubbingClaimIDs.IdentityID
		  ,[ClaimPaymentID]
		  ,[BeginRowDate]
		  ,[EndRowDate]
		  ,[ClaimPaymentRecordCreateTimestamp]
		  ,[ServiceTypeCode]
		  ,[PaymentTypeCode]
		  ,[PaymentScheduleUserID]
		  ,[ApproverUserID]
		  ,[CompanyFundCode]
		  ,[CompanyFundBankID]
		  ,[CompanyFundBankSequenceID]
		  ,[ClaimPaymentTransmissionMethodCode]
		  ,[DirectDepositCode]
		  ,[ClaimPaymentAmount]
		  ,[PayeeCustomerID]
		  ,[PayeeInternalSequenceID]
		  ,[RoutingMethodCode]
		  ,[ReissueCode]
		  ,[PaymentPeriodBeginDate]
		  ,[PaymentPeriodEndDate]
		  ,[ClaimPaymentDisplayID]
		  ,[PolicyFICAMatchIndicatorCode]
		  ,[AlternateFundingTypeCode]
		  ,[CheckDate]
		  ,[ExtractDate]
	  FROM [dbo].[basClaimPayment]
		inner join dbo.ScrubbingClaimIDs
			on dbo.ScrubbingClaimIDs.ClaimID = dbo.[basClaimPayment].ClaimID
				and dbo.ScrubbingClaimIDs.mapJobID = @NewJobID
	where [dbo].[basClaimPayment].mapJobID = @OldJobID
	and not exists (select *
					from dbo.[basClaimPayment]
					where dbo.[basClaimPayment].mapJobID = @NewJobID
					and [dbo].[basClaimPayment].ClaimID = dbo.ScrubbingClaimIDs.IdentityID)

	raiserror('INSERT INTO [dbo].[basClaimPayment]',0,1) with nowait


	INSERT INTO [dbo].[basClaimPaymentDetail]
			   ([mapClientID]
			   ,[mapJobID]
			   ,[mapFileLoadLogID]
			   ,[ClaimID]
			   ,[ClaimPaymentID]
			   ,[BeginRowDate]
			   ,[EndRowDate]
			   ,[ComponentCode]
			   ,[BeginDate]
			   ,[SecondaryJurisdictionCode]
			   ,[SecondaryJurisdictionTypeCode]
			   ,[EndDate]
			   ,[ComponentAmount]
			   ,[AdvisetoPayServiceBenefitPercent]
			   ,[EOBTextID]
			   ,[ExtractDate])
	SELECT [mapClientID]
		  ,@NewJobID
		  ,[mapFileLoadLogID]
		  ,dbo.ScrubbingClaimIDs.IdentityID
		  ,[ClaimPaymentID]
		  ,[BeginRowDate]
		  ,[EndRowDate]
		  ,[ComponentCode]
		  ,[BeginDate]
		  ,[SecondaryJurisdictionCode]
		  ,[SecondaryJurisdictionTypeCode]
		  ,[EndDate]
		  ,[ComponentAmount]
		  ,[AdvisetoPayServiceBenefitPercent]
		  ,[EOBTextID]
		  ,[ExtractDate]
	  FROM [dbo].[basClaimPaymentDetail]
		inner join dbo.ScrubbingClaimIDs
			on dbo.ScrubbingClaimIDs.ClaimID = dbo.[basClaimPaymentDetail].ClaimID
				and dbo.ScrubbingClaimIDs.mapJobID = @NewJobID
	where [dbo].[basClaimPaymentDetail].mapJobID = @OldJobID
	and not exists (select *
					from dbo.[basClaimPaymentDetail]
					where dbo.[basClaimPaymentDetail].mapJobID = @NewJobID
					and [dbo].[basClaimPaymentDetail].ClaimID = dbo.ScrubbingClaimIDs.IdentityID)

	raiserror('INSERT INTO [dbo].[basClaimPaymentDetail]',0,1) with nowait

	INSERT INTO [dbo].[basClaimPaymentStatus]
			   ([mapClientID]
			   ,[mapJobID]
			   ,[mapFileLoadLogID]
			   ,[ClaimID]
			   ,[ClaimPaymentID]
			   ,[PaymentStatusRecordCreateTimestamp]
			   ,[BeginRowDate]
			   ,[EndRowDate]
			   ,[UserCreateID]
			   ,[ClaimPaymentStatusCode]
			   ,[SourceModuleID]
			   ,[BatchCycleDate]
			   ,[ExtractDate])
	SELECT [mapClientID]
		  ,@NewJobID
		  ,[mapFileLoadLogID]
		  ,dbo.ScrubbingClaimIDs.IdentityID
		  ,[ClaimPaymentID]
		  ,[PaymentStatusRecordCreateTimestamp]
		  ,[BeginRowDate]
		  ,[EndRowDate]
		  ,[UserCreateID]
		  ,[ClaimPaymentStatusCode]
		  ,[SourceModuleID]
		  ,[BatchCycleDate]
		  ,[ExtractDate]
	  FROM [dbo].[basClaimPaymentStatus]
		inner join dbo.ScrubbingClaimIDs
			on dbo.ScrubbingClaimIDs.ClaimID = dbo.[basClaimPaymentStatus].ClaimID
				and dbo.ScrubbingClaimIDs.mapJobID = @NewJobID
	where [dbo].[basClaimPaymentStatus].mapJobID = @OldJobID
	and not exists (select *
					from dbo.[basClaimPaymentStatus]
					where dbo.[basClaimPaymentStatus].mapJobID = @NewJobID
					and [dbo].[basClaimPaymentStatus].ClaimID = dbo.ScrubbingClaimIDs.IdentityID)

	raiserror('INSERT INTO [dbo].[basClaimPaymentStatus]',0,1) with nowait

	INSERT INTO [dbo].[basClaimPhoneNumbers]
			   ([mapClientID]
			   ,[mapJobID]
			   ,[mapFileLoadLogID]
			   ,[ClaimID]
			   ,[SSN]
			   ,[AreaCode]
			   ,[TelephoneNumber]
			   ,[RowCreateDate])
	SELECT [mapClientID]
		  ,@NewJobID
		  ,[mapFileLoadLogID]
		  ,dbo.ScrubbingClaimIDs.IdentityID
		  ,'111-11-1111'
		  ,[AreaCode]
		  ,[TelephoneNumber]
		  ,[RowCreateDate]
	  FROM [dbo].[basClaimPhoneNumbers]
		inner join dbo.ScrubbingClaimIDs
			on dbo.ScrubbingClaimIDs.ClaimID = dbo.[basClaimPhoneNumbers].ClaimID
				and dbo.ScrubbingClaimIDs.mapJobID = @NewJobID
		--inner join dbo.ScrubbingPIIDetails
		--	on dbo.ScrubbingPIIDetails.ScrubbedTaxPayerID = replace([dbo].[basClaimPhoneNumbers].SSN,'-','')
		--		and dbo.ScrubbingPIIDetails.mapJobID = @NewJobID

	where [dbo].[basClaimPhoneNumbers].mapJobID = @OldJobID
	and not exists (select *
					from dbo.[basClaimPhoneNumbers]
					where dbo.[basClaimPhoneNumbers].mapJobID = @NewJobID
					and [dbo].[basClaimPhoneNumbers].ClaimID = dbo.ScrubbingClaimIDs.IdentityID)

	raiserror('INSERT INTO [dbo].[basClaimPhoneNumbers]',0,1) with nowait

	INSERT INTO [dbo].[basClaimStatus]
			   ([mapClientID]
			   ,[mapJobID]
			   ,[mapFileLoadLogID]
			   ,[ClaimID]
			   ,[BeginRowDate]
			   ,[EndRowDate]
			   ,[RowCreateDate]
			   ,[UserCreateID]
			   ,[UserUpdateID]
			   ,[UserGroupID]
			   ,[ClaimStatusEventCode]
			   ,[ClaimStatusTypeCode]
			   ,[ClaimStatusReasonCode]
			   ,[ClaimStatusEffectiveDate]
			   ,[ExtractDate])
	SELECT [mapClientID]
		  ,@NewJobID
		  ,[mapFileLoadLogID]
		  ,dbo.ScrubbingClaimIDs.IdentityID
		  ,[BeginRowDate]
		  ,[EndRowDate]
		  ,[RowCreateDate]
		  ,[UserCreateID]
		  ,[UserUpdateID]
		  ,[UserGroupID]
		  ,[ClaimStatusEventCode]
		  ,[ClaimStatusTypeCode]
		  ,[ClaimStatusReasonCode]
		  ,[ClaimStatusEffectiveDate]
		  ,[ExtractDate]
	  FROM [dbo].[basClaimStatus]
		inner join dbo.ScrubbingClaimIDs
			on dbo.ScrubbingClaimIDs.ClaimID = dbo.[basClaimStatus].ClaimID
				and dbo.ScrubbingClaimIDs.mapJobID = @NewJobID

	where [dbo].[basClaimStatus].mapJobID = @OldJobID
	and not exists (select *
					from dbo.[basClaimStatus]
					where dbo.[basClaimStatus].mapJobID = @NewJobID
					and [dbo].[basClaimStatus].ClaimID = dbo.ScrubbingClaimIDs.IdentityID)

	raiserror('INSERT INTO [dbo].[basClaimStatus]',0,1) with nowait


	INSERT INTO [dbo].[basClaimStatusRefTable]
			   ([mapClientID]
			   ,[mapJobID]
			   ,[mapFileLoadLogID]
			   ,[ClaimStatusEventCode]
			   ,[ClaimStatusTypeCode]
			   ,[ClaimStatusReasonCode]
			   ,[BeginDate]
			   ,[EndDate]
			   ,[RowCreateDate]
			   ,[UserCreateID]
			   ,[UserUpdateID]
			   ,[RowUpdateDate]
			   ,[UserGroupID]
			   ,[SystemGeneratedCode]
			   ,[CPSClaimStatusCode]
			   ,[CPSRecoveryCode]
			   ,[ReserveTypeCode]
			   ,[STDMajorStatusCode]
			   ,[STDConvertCode]
			   ,[ClaimStatusPayCode]
			   ,[EffectiveDateRequiredCode]
			   ,[FirstAdministrativeAreaCode]
			   ,[SecondAdministrativeAreaCode]
			   ,[ThirdAdministrativeAreaCode]
			   ,[FourthAdministrativeAreaCode]
			   ,[FifthAdministrativeAreaCode]
			   ,[RTWIndicatorCode]
			   ,[FirstClaimTypeCode]
			   ,[SecondClaimTypeCode]
			   ,[ThirdClaimTypeCode]
			   ,[FourthClaimTypeCode]
			   ,[FifthClaimTypeCode]
			   ,[SixthClaimTypeCode]
			   ,[SeventhClaimTypeCode]
			   ,[EighthClaimTypeCode]
			   ,[NinthClaimTypeCode]
			   ,[TenthClaimTypeCode]
			   ,[ClaimStatusReasonEditCode])
	SELECT [mapClientID]
		  ,@NewJobID
		  ,[mapFileLoadLogID]
		  ,[ClaimStatusEventCode]
		  ,[ClaimStatusTypeCode]
		  ,[ClaimStatusReasonCode]
		  ,[BeginDate]
		  ,[EndDate]
		  ,[RowCreateDate]
		  ,[UserCreateID]
		  ,[UserUpdateID]
		  ,[RowUpdateDate]
		  ,[UserGroupID]
		  ,[SystemGeneratedCode]
		  ,[CPSClaimStatusCode]
		  ,[CPSRecoveryCode]
		  ,[ReserveTypeCode]
		  ,[STDMajorStatusCode]
		  ,[STDConvertCode]
		  ,[ClaimStatusPayCode]
		  ,[EffectiveDateRequiredCode]
		  ,[FirstAdministrativeAreaCode]
		  ,[SecondAdministrativeAreaCode]
		  ,[ThirdAdministrativeAreaCode]
		  ,[FourthAdministrativeAreaCode]
		  ,[FifthAdministrativeAreaCode]
		  ,[RTWIndicatorCode]
		  ,[FirstClaimTypeCode]
		  ,[SecondClaimTypeCode]
		  ,[ThirdClaimTypeCode]
		  ,[FourthClaimTypeCode]
		  ,[FifthClaimTypeCode]
		  ,[SixthClaimTypeCode]
		  ,[SeventhClaimTypeCode]
		  ,[EighthClaimTypeCode]
		  ,[NinthClaimTypeCode]
		  ,[TenthClaimTypeCode]
		  ,[ClaimStatusReasonEditCode]
	  FROM [dbo].[basClaimStatusRefTable]
	where [dbo].[basClaimStatusRefTable].mapJobID = @OldJobID
	and not exists (select *
					from dbo.[basClaimStatusRefTable] csrt2
					where csrt2.mapJobID = @NewJobID
					and dbo.[basClaimStatusRefTable].mapFileLoadLogID = csrt2.mapFileLoadLogID
					)

	raiserror('INSERT INTO [dbo].[basClaimStatusRefTable]',0,1) with nowait


	
	create table #MostRecentInsuredClaimInfo
	(
		mapFileLoadLogID int,
		EmployeeCustomerID int,
		ExtractDate datetime
	)

	insert into #MostRecentInsuredClaimInfo
	select mapFileLoadLogID,
		EmployeeCustomerID,
		max(ExtractDate) as ExtractDate
	from dbo.basInsuredClaimInfo
	where mapJobID = @OldJobID
	group by mapFileLoadLogID,
		EmployeeCustomerID

	create table #MostRecentInsuredClaimInfoWithClaimID
	(
		mapFileLoadLogID int,
		EmployeeCustomerID int,
		ClaimID int,
		ExtractDate datetime
	)

	insert into #MostRecentInsuredClaimInfoWithClaimID
	select dbo.basInsuredClaimInfo.mapFileLoadLogID,
		dbo.basInsuredClaimInfo.EmployeeCustomerID,
		max(ClaimID) as ClaimID,
		dbo.basInsuredClaimInfo.ExtractDate
	from dbo.basInsuredClaimInfo
		inner join #MostRecentInsuredClaimInfo
			on #MostRecentInsuredClaimInfo.mapFileLoadLogID = dbo.basInsuredClaimInfo.mapFileLoadLogID
				and #MostRecentInsuredClaimInfo.EmployeeCustomerID = dbo.basInsuredClaimInfo.EmployeeCustomerID
				and #MostRecentInsuredClaimInfo.ExtractDate = dbo.basInsuredClaimInfo.ExtractDate
	where mapJobID = @OldJobID
	group by dbo.basInsuredClaimInfo.mapFileLoadLogID,
		dbo.basInsuredClaimInfo.EmployeeCustomerID,
		dbo.basInsuredClaimInfo.ExtractDate



	/**********************************
	Loading in the BAS TaxpayerID table
	For Thomson Reuters
	**********************************/

	insert into dbo.ScrubbingPIIDetails
	select distinct @NewJobID,
		replace(TaxPayerID,'-',''),
		null,
		[dbo].[basIndividualName].LastName,
		null,
		[dbo].[basIndividualName].FirstName,
		null,
		dbo.basInsuredClaimInfo.EmployeeID,
		null,
		null,
		null
	from dbo.basTaxPayerID																							
		inner join dbo.[basIndividualName]
			on [dbo].[basIndividualName].CustomerID = dbo.[basTaxPayerID].CustomerID
				and dbo.[basIndividualName].mapFileLoadLogID = dbo.[basTaxPayerID].mapFileLoadLogID
				and [dbo].[basIndividualName].mapJobID = @OldJobID
		inner join dbo.basInsuredClaimInfo
			on dbo.basInsuredClaimInfo.EmployeeCustomerID = dbo.[basTaxPayerID].CustomerID
				and dbo.basInsuredClaimInfo.mapFileLoadLogID = dbo.[basTaxPayerID].mapFileLoadLogID
				and [dbo].basInsuredClaimInfo.mapJobID = @OldJobID
		inner join #MostRecentInsuredClaimInfoWithClaimID
			on #MostRecentInsuredClaimInfoWithClaimID.mapFileLoadLogID = dbo.basInsuredClaimInfo.mapFileLoadLogID
				and #MostRecentInsuredClaimInfoWithClaimID.EmployeeCustomerID = dbo.basInsuredClaimInfo.EmployeeCustomerID
				and #MostRecentInsuredClaimInfoWithClaimID.ExtractDate = dbo.basInsuredClaimInfo.ExtractDate
				and #MostRecentInsuredClaimInfoWithClaimID.ClaimID = dbo.basInsuredClaimInfo.ClaimID
	where dbo.basTaxPayerID.mapjobid = @OldJobID	
	and not exists (select *
					from dbo.ScrubbingPIIDetails
					where dbo.ScrubbingPIIDetails.OriginalTaxPayerID = replace(TaxPayerID,'-','')					
			and dbo.ScrubbingPIIDetails.mapJobID = @NewJobID)

	raiserror('insert into dbo.ScrubbingPIIDetails',0,1) with nowait



	/****************************************************************
	This block assigns the ScrubbedTaxPayerID/ScrubbedLastName field 
	in the scrubbed data for the newly added BAS data.
	*****************************************************************/

	update dbo.ScrubbingPIIDetails
		set ScrubbedTaxPayerID = char(IdentityID / power(10,8) % 10 + 48) +
			char(IdentityID / power(10,7) % 10 + 48) +
			char(IdentityID / power(10,6) % 10 + 48) +
			char(IdentityID / power(10,5) % 10 + 48) +
			char(IdentityID / power(10,4) % 10 + 48) +
			char(IdentityID / power(10,3) % 10 + 48) +
			char(IdentityID / power(10,2) % 10 + 48) +
			char(IdentityID / 10 % 10 + 48) +
			char(IdentityID % 10 + 48),
		ScrubbedLastName = char(IdentityID / power(26,5) % 26 + 65) +
			char(IdentityID / power(26,4) % 26 + 65) +
			char(IdentityID / power(26,3) % 26 + 65) +
			char(IdentityID / power(26,2) % 26 + 65) +
			char(IdentityID / 26 % 26 + 65) +
			char(IdentityID % 26 + 65),
		ScrubbedFirstName = char(IdentityID / power(26,5) % 26 + 65) +
			char(IdentityID / power(26,4) % 26 + 65) +
			char(IdentityID / power(26,3) % 26 + 65) +
			char(IdentityID / power(26,2) % 26 + 65) +
			char(IdentityID / 26 % 26 + 65) +
			char(IdentityID % 26 + 65),
		ScrubbedEmployeeID = IdentityID
	where mapJobID = @NewJobID
	and ScrubbedTaxPayerID is null
		
	raiserror('update dbo.ScrubbingPIIDetails',0,1) with nowait

	INSERT INTO [dbo].[basTaxPayerID]
			   ([mapClientID]
			   ,[mapJobID]
			   ,[mapFileLoadLogID]
			   ,[CustomerID]
			   ,[TaxPayerTypeCode]
			   ,[BeginRowDate]
			   ,[EndRowDate]
			   ,[RowCreateDate]
			   ,[TaxPayerID]
			   ,[TaxPayerJurisdictionID]
			   ,[UserCreateID]
			   ,[UserUpdateID]
			   ,[InvalidReasonCode]
			   ,[ExtractDate])
	select [dbo].[basTaxPayerID].[mapClientID]
			   ,@NewJobID
			   ,[dbo].[basTaxPayerID].[mapFileLoadLogID]
			   ,[dbo].[basTaxPayerID].[CustomerID]
			   ,[TaxPayerTypeCode]
			   ,[dbo].[basTaxPayerID].[BeginRowDate]
			   ,[dbo].[basTaxPayerID].[EndRowDate]
			   ,[dbo].[basTaxPayerID].[RowCreateDate]
			  ,left(dbo.ScrubbingPIIDetails.ScrubbedTaxPayerID,3) + '-'
				+ substring(dbo.ScrubbingPIIDetails.ScrubbedTaxPayerID,4,2) + '-'
				+ right(dbo.ScrubbingPIIDetails.ScrubbedTaxPayerID,4)
			   ,[TaxPayerJurisdictionID]
			   ,[dbo].[basTaxPayerID].[UserCreateID]
			   ,[dbo].[basTaxPayerID].[UserUpdateID]
			   ,[InvalidReasonCode]
			   ,[dbo].[basTaxPayerID].[ExtractDate]
	from [dbo].[basTaxPayerID]
		inner join dbo.BasIndividualName
			on dbo.basIndividualName.CustomerID = dbo.basTaxPayerID.CustomerID
				and dbo.basIndividualName.mapJobID = @OldJobID
		inner join dbo.ScrubbingPIIDetails
			on REPLACE([dbo].[basTaxPayerID].TaxPayerID,'-','') = dbo.ScrubbingPIIDetails.OriginalTaxPayerID
				and dbo.basIndividualName.LastName = dbo.ScrubbingPIIDetails.OriginalLastName
				and [dbo].ScrubbingPIIDetails.mapJobID = @NewJobID	
		inner join dbo.basInsuredClaimInfo
			on dbo.ScrubbingPIIDetails.OriginalEmployeeID = dbo.basInsuredClaimInfo.EmployeeID
				and dbo.basInsuredClaimInfo.EmployeeCustomerID = dbo.basIndividualName.CustomerID
				and dbo.basInsuredClaimInfo.mapJobID = @OldJobID
		inner join #MostRecentInsuredClaimInfoWithClaimID
			on #MostRecentInsuredClaimInfoWithClaimID.mapFileLoadLogID = dbo.basInsuredClaimInfo.mapFileLoadLogID
				and #MostRecentInsuredClaimInfoWithClaimID.EmployeeCustomerID = dbo.basInsuredClaimInfo.EmployeeCustomerID
				and #MostRecentInsuredClaimInfoWithClaimID.ExtractDate = dbo.basInsuredClaimInfo.ExtractDate
				and #MostRecentInsuredClaimInfoWithClaimID.ClaimID = dbo.basInsuredClaimInfo.ClaimID
	where [dbo].[basTaxPayerID].mapjobid = @OldJobID
	and not exists (select *
					from [dbo].[basTaxPayerID] tax2
					where tax2.mapJobID = @NewJobID
						and tax2.[mapFileLoadLogID] = [dbo].[basTaxPayerID].[mapFileLoadLogID]
						and replace(tax2.[TaxPayerID],'-','') = dbo.ScrubbingPIIDetails.ScrubbedTaxPayerID)

	raiserror('INSERT INTO [dbo].[basTaxPayerID]',0,1) with nowait


INSERT INTO [dbo].[basInsuredClaimInfo]
           ([mapClientID]
           ,[mapJobID]
           ,[mapFileLoadLogID]
           ,[ClaimID]
           ,[BeginRowDate]
           ,[EndRowDate]
           ,[EmployeeCustomerID]
           ,[EmployeeHireDate]
           ,[RetireeIndicatorCode]
           ,[EmployeeID]
           ,[RowCreateDate]
           ,[UserCreateID]
           ,[UserUpdateID]
           ,[ExtractDate])
SELECT [dbo].[basInsuredClaimInfo].[mapClientID]
      ,@NewJobID
      ,[dbo].[basInsuredClaimInfo].[mapFileLoadLogID]
      ,dbo.ScrubbingClaimIDs.IdentityID
      ,[dbo].[basInsuredClaimInfo].[BeginRowDate]
      ,[dbo].[basInsuredClaimInfo].[EndRowDate]
      ,[dbo].[basInsuredClaimInfo].[EmployeeCustomerID]
      ,[EmployeeHireDate]
      ,[RetireeIndicatorCode]
      ,dbo.ScrubbingPIIDetails.ScrubbedEmployeeID
      ,[dbo].[basInsuredClaimInfo].[RowCreateDate]
      ,[dbo].[basInsuredClaimInfo].[UserCreateID]
      ,[dbo].[basInsuredClaimInfo].[UserUpdateID]
      ,[dbo].[basInsuredClaimInfo].[ExtractDate]
  FROM [dbo].[basInsuredClaimInfo]
		inner join #MostRecentInsuredClaimInfoWithClaimID
			on #MostRecentInsuredClaimInfoWithClaimID.mapFileLoadLogID = dbo.basInsuredClaimInfo.mapFileLoadLogID
				and #MostRecentInsuredClaimInfoWithClaimID.EmployeeCustomerID = dbo.basInsuredClaimInfo.EmployeeCustomerID
				and #MostRecentInsuredClaimInfoWithClaimID.ExtractDate = dbo.basInsuredClaimInfo.ExtractDate
				and #MostRecentInsuredClaimInfoWithClaimID.ClaimID = dbo.basInsuredClaimInfo.ClaimID
		inner join [dbo].[basTaxPayerID]
			on [dbo].[basInsuredClaimInfo].EmployeeCustomerID = [dbo].[basTaxPayerID].CustomerID
				and [dbo].[basTaxPayerID].mapJobID = @OldJobID
		inner join dbo.BasIndividualName
			on dbo.basIndividualName.CustomerID = dbo.basTaxPayerID.CustomerID
				and dbo.basIndividualName.mapJobID = @OldJobID
		inner join dbo.ScrubbingPIIDetails
			on REPLACE([dbo].[basTaxPayerID].TaxPayerID,'-','') = dbo.ScrubbingPIIDetails.OriginalTaxPayerID
				and dbo.basIndividualName.LastName = dbo.ScrubbingPIIDetails.OriginalLastName
				and dbo.basInsuredClaimInfo.EmployeeID = dbo.ScrubbingPIIDetails.OriginalEmployeeID
				and [dbo].ScrubbingPIIDetails.mapJobID = @NewJobID	
		inner join dbo.ScrubbingClaimIDs
			on dbo.ScrubbingClaimIDs.ClaimID = dbo.[basInsuredClaimInfo].ClaimID
				and dbo.ScrubbingClaimIDs.mapJobID = @NewJobID

	where [dbo].[basInsuredClaimInfo].mapJobID = @OldJobID
	  and not exists (select *
					  from dbo.[basInsuredClaimInfo] claimInfo2
					  where claimInfo2.mapJobID = @NewJobID
						and claimInfo2.EmployeeCustomerID = dbo.basInsuredClaimInfo.EmployeeCustomerID)           

	raiserror('INSERT INTO [dbo].[[basInsuredClaimInfo]]',0,1) with nowait

	-------------------------------------

	
	/**********************************
	Loading in the BAS TaxpayerID table
	For Thomson Reuters
	**********************************/

	insert into dbo.ScrubbingPIIDetails
	select distinct @NewJobID,
		replace(TaxPayerID,'-',''),
		null,
		[dbo].tcsIndividualInfo.LastName,
		null,
		[dbo].tcsIndividualInfo.FirstName,
		null,
		dbo.tcsIndividualInfo.EmployeeID,
		null,
		null,
		null
	from dbo.tcsIndividualInfo																							
	where dbo.tcsIndividualInfo.mapjobid = @OldJobID	
	and not exists (select *
					from dbo.ScrubbingPIIDetails
					where dbo.ScrubbingPIIDetails.OriginalTaxPayerID = replace(TaxPayerID,'-','')					
			and dbo.ScrubbingPIIDetails.mapJobID = @NewJobID)

	raiserror('insert into dbo.ScrubbingPIIDetails',0,1) with nowait



	/****************************************************************
	This block assigns the ScrubbedTaxPayerID/ScrubbedLastName field 
	in the scrubbed data for the newly added BAS data.
	*****************************************************************/

	update dbo.ScrubbingPIIDetails
		set ScrubbedTaxPayerID = char(IdentityID / power(10,8) % 10 + 48) +
			char(IdentityID / power(10,7) % 10 + 48) +
			char(IdentityID / power(10,6) % 10 + 48) +
			char(IdentityID / power(10,5) % 10 + 48) +
			char(IdentityID / power(10,4) % 10 + 48) +
			char(IdentityID / power(10,3) % 10 + 48) +
			char(IdentityID / power(10,2) % 10 + 48) +
			char(IdentityID / 10 % 10 + 48) +
			char(IdentityID % 10 + 48),
		ScrubbedLastName = char(IdentityID / power(26,5) % 26 + 65) +
			char(IdentityID / power(26,4) % 26 + 65) +
			char(IdentityID / power(26,3) % 26 + 65) +
			char(IdentityID / power(26,2) % 26 + 65) +
			char(IdentityID / 26 % 26 + 65) +
			char(IdentityID % 26 + 65),
		ScrubbedFirstName = char(IdentityID / power(26,5) % 26 + 65) +
			char(IdentityID / power(26,4) % 26 + 65) +
			char(IdentityID / power(26,3) % 26 + 65) +
			char(IdentityID / power(26,2) % 26 + 65) +
			char(IdentityID / 26 % 26 + 65) +
			char(IdentityID % 26 + 65),
		ScrubbedEmployeeID = IdentityID
	where mapJobID = @NewJobID
	and ScrubbedTaxPayerID is null
		
	raiserror('update dbo.ScrubbingPIIDetails',0,1) with nowait

INSERT INTO [dbo].[tcsIndividualInfo]
           ([mapJobID]
           ,[mapClientID]
           ,[mapFileLoadLogID]
           ,[CustomerNumber]
           ,[EmployeeID]
           ,[BeginRowDate]
           ,[BeginRowTime]
           ,[LoadRecordCreateTimestamp]
           ,[EmployeeIdentifierTypeCode]
           ,[LastName]
           ,[FirstName]
           ,[MiddleName]
           ,[FirstLineAddress]
           ,[SecondLineAddress]
           ,[ThirdLineAddress]
           ,[CityName]
           ,[SecondaryJurisdictionCode]
           ,[PostalCode]
           ,[CountryCode]
           ,[WorkLocationJurisdictionCode]
           ,[BirthDate]
           ,[GenderCode]
           ,[MaritalStatusCode]
           ,[JobTitleText]
           ,[EmployHireDate]
           ,[OriginalHireDate]
           ,[EmployTerminationDate]
           ,[EmployStatusCode]
           ,[WorkWeekScheduledHourQuantity]
           ,[LastEarningChangeDate]
           ,[AccomodateRestrictionLimitCode]
           ,[AccomodateSickPayHourQuantity]
           ,[KeyEmployeeCode]
           ,[HoursWorkedLastTwelveMonthsQuantity]
           ,[OfficeName]
           ,[TaxpayerID]
           ,[EarningTypeCode]
           ,[WarehouseActionCode]
           ,[WarehouseCurrentRowIndicator]
           ,[WarehouseLoadTimestamp])
SELECT @NewJobID
      ,[mapClientID]
      ,[mapFileLoadLogID]
      ,[CustomerNumber]
      ,dbo.ScrubbingPIIDetails.ScrubbedEmployeeID
      ,[BeginRowDate]
      ,[BeginRowTime]
      ,[LoadRecordCreateTimestamp]
      ,[EmployeeIdentifierTypeCode]
      ,dbo.ScrubbingPIIDetails.ScrubbedLastName
      ,dbo.ScrubbingPIIDetails.ScrubbedFirstName
      ,[MiddleName]
      ,'111 First Line Address'
      ,'222 Second Line Address'
      ,'333 Third Line Address'
      ,[CityName]
      ,[SecondaryJurisdictionCode]
      ,[PostalCode]
      ,[CountryCode]
      ,[WorkLocationJurisdictionCode]
      ,[BirthDate]
      ,[GenderCode]
      ,[MaritalStatusCode]
      ,[JobTitleText]
      ,[EmployHireDate]
      ,[OriginalHireDate]
      ,[EmployTerminationDate]
      ,[EmployStatusCode]
      ,[WorkWeekScheduledHourQuantity]
      ,[LastEarningChangeDate]
      ,[AccomodateRestrictionLimitCode]
      ,[AccomodateSickPayHourQuantity]
      ,[KeyEmployeeCode]
      ,[HoursWorkedLastTwelveMonthsQuantity]
      ,[OfficeName]
      ,left(dbo.ScrubbingPIIDetails.ScrubbedTaxPayerID,3) + '-'
				+ substring(dbo.ScrubbingPIIDetails.ScrubbedTaxPayerID,4,2) + '-'
				+ right(dbo.ScrubbingPIIDetails.ScrubbedTaxPayerID,4)
      ,[EarningTypeCode]
      ,[WarehouseActionCode]
      ,[WarehouseCurrentRowIndicator]
      ,[WarehouseLoadTimestamp]
  FROM [dbo].[tcsIndividualInfo]
		inner join dbo.ScrubbingPIIDetails
			on REPLACE([dbo].[tcsIndividualInfo].TaxPayerID,'-','') = dbo.ScrubbingPIIDetails.OriginalTaxPayerID
				and dbo.[tcsIndividualInfo].LastName = dbo.ScrubbingPIIDetails.OriginalLastName
				and dbo.[tcsIndividualInfo].EmployeeID = dbo.ScrubbingPIIDetails.OriginalEmployeeID
				and [dbo].ScrubbingPIIDetails.mapJobID = @NewJobID	
where [dbo].[tcsIndividualInfo].mapJobID = @OldJobID


	raiserror('insert into dbo.[tcsIndividualInfo]',0,1) with nowait

	---------------------------

	INSERT INTO [dbo].[basIndividualName]
			   ([mapClientID]
			   ,[mapJobID]
			   ,[mapFileLoadLogID]
			   ,[CustomerID]
			   ,[BeginRowDate]
			   ,[EndRowDate]
			   ,[UserCreateID]
			   ,[LastName]
			   ,[FirstName]
			   ,[MiddleName]
			   ,[SuffixText]
			   ,[PrefixCode]
			   ,[MatchLastName]
			   ,[MatchFirstName]
			   ,[ExtractDate])
	Select 
				[dbo].[basIndividualName].[mapClientID]
			   ,@NewJobID
			   ,[dbo].[basIndividualName].[mapFileLoadLogID]
			   ,[dbo].[basIndividualName].[CustomerID]
			   ,[dbo].[basIndividualName].[BeginRowDate]
			   ,[dbo].[basIndividualName].[EndRowDate]
			   ,[dbo].[basIndividualName].[UserCreateID]
			   ,dbo.ScrubbingPIIDetails.ScrubbedLastName
			   ,dbo.ScrubbingPIIDetails.ScrubbedFirstName
			   ,[MiddleName]
			   ,[SuffixText]
			   ,[PrefixCode]
			   ,[MatchLastName]
			   ,[MatchFirstName]
			   ,[dbo].[basIndividualName].[ExtractDate]
	  FROM [dbo].[basIndividualName]
		inner join dbo.basTaxPayerID
			on dbo.basIndividualName.CustomerID = dbo.basTaxPayerID.CustomerID
				and dbo.basTaxPayerID.mapJobID = @OldJobID
		Inner Join dbo.ScrubbingPIIDetails
			on replace([dbo].basTaxPayerID.TaxPayerID,'-','') = dbo.ScrubbingPIIDetails.OriginalTaxPayerID
				and dbo.basIndividualName.LastName = dbo.ScrubbingPIIDetails.OriginalLastName
				and dbo.ScrubbingPIIDetails.mapJobID = @NewJobID
		inner join dbo.basInsuredClaimInfo
			on dbo.ScrubbingPIIDetails.OriginalEmployeeID = dbo.basInsuredClaimInfo.EmployeeID
				and dbo.basInsuredClaimInfo.EmployeeCustomerID = dbo.basIndividualName.CustomerID
				and dbo.basInsuredClaimInfo.mapJobID = @OldJobID
		inner join #MostRecentInsuredClaimInfoWithClaimID
			on #MostRecentInsuredClaimInfoWithClaimID.mapFileLoadLogID = dbo.basInsuredClaimInfo.mapFileLoadLogID
				and #MostRecentInsuredClaimInfoWithClaimID.EmployeeCustomerID = dbo.basInsuredClaimInfo.EmployeeCustomerID
				and #MostRecentInsuredClaimInfoWithClaimID.ExtractDate = dbo.basInsuredClaimInfo.ExtractDate
				and #MostRecentInsuredClaimInfoWithClaimID.ClaimID = dbo.basInsuredClaimInfo.ClaimID
	  where [dbo].[basIndividualName].mapJobID = @OldJobID
	  and not exists (select *
					  from dbo.[basIndividualName] name2
					  where name2.mapJobID = @NewJobID
						and name2.CustomerID = dbo.basIndividualName.CustomerID)           
           
	raiserror('INSERT INTO [dbo].[basIndividualName]',0,1) with nowait


	INSERT INTO [dbo].[basIndividualAddress]
			   ([mapClientID]
			   ,[mapJobID]
			   ,[mapFileLoadLogID]
			   ,[CustomerID]
			   ,[InternalSequenceID]
			   ,[LocationStatusCode]
			   ,[BeginRowDate]
			   ,[EndRowDate]
			   ,[RowCreateDate]
			   ,[BeginDate]
			   ,[EndDate]
			   ,[UserCreateID]
			   ,[UserUpdateID]
			   ,[FirstLineAddress]
			   ,[SecondLineAddress]
			   ,[ThirdLineAddress]
			   ,[CityName]
			   ,[SecondaryJurisdictionTypeCode]
			   ,[SecondaryJurisdictionCode]
			   ,[CountyCode]
			   ,[PostalCode]
			   ,[AddressCorrectionBypassCode]
			   ,[SourceModuleID]
			   ,[InvalidReasonCode]
			   ,[ExtractDate])
	Select		
				[mapClientID]
			   ,@NewJobID
			   ,[mapFileLoadLogID]
			   ,[CustomerID]
			   ,[InternalSequenceID]
			   ,[LocationStatusCode]
			   ,[BeginRowDate]
			   ,[EndRowDate]
			   ,[RowCreateDate]
			   ,[BeginDate]
			   ,[EndDate]
			   ,[UserCreateID]
			   ,[UserUpdateID]
			   ,'111 First Line Address'
			   ,case
				when [SecondLineAddress] is not null
					then '222 Second Line Address'
				end
			   ,case
				when [ThirdLineAddress] is not null
					then '333 Third Line Address'
				end
			   ,[CityName]
			   ,[SecondaryJurisdictionTypeCode]
			   ,[SecondaryJurisdictionCode]
			   ,[CountyCode]
			   ,[PostalCode]
			   ,[AddressCorrectionBypassCode]
			   ,[SourceModuleID]
			   ,[InvalidReasonCode]
			   ,[ExtractDate]          
	FROM [dbo].[basIndividualAddress]
	  where [dbo].[basIndividualAddress].mapJobID = @OldJobID
	  and not exists (select *
					  from dbo.[basIndividualAddress] ia2
					  where ia2.mapJobID = @NewJobID
							and dbo.[basIndividualAddress].mapFileLoadLogID = ia2.mapFileLoadLogID
					  ) 
				  
	raiserror('INSERT INTO [dbo].[basIndividualAddress]',0,1) with nowait

			  
	INSERT INTO [dbo].[basIndividualPlan]
			   ([mapClientID]
			   ,[mapJobID]
			   ,[mapFileLoadLogID]
			   ,[ClaimID]
			   ,[PlanID]
			   ,[BeginRowDate]
			   ,[EndRowDate]
			   ,[RowCreateDate]
			   ,[AgreementID]
			   ,[PackageID]
			   ,[ProductID]
			   ,[ProductEligibilityGroupID]
			   ,[EligibilityGroupLabelCode]
			   ,[ChoiceID]
			   ,[PlanLevelCode]
			   ,[UserCreateID]
			   ,[UserUpdateID]
			   ,[InvalidReasonCode]
			   ,[ExtractDate])
	SELECT 

				[mapClientID]
			   ,@NewJobID
			   ,[mapFileLoadLogID]
			   ,dbo.ScrubbingClaimIDs.IdentityID
			   ,[PlanID]
			   ,[BeginRowDate]
			   ,[EndRowDate]
			   ,[RowCreateDate]
			   ,[AgreementID]
			   ,[PackageID]
			   ,[ProductID]
			   ,[ProductEligibilityGroupID]
			   ,[EligibilityGroupLabelCode]
			   ,[ChoiceID]
			   ,[PlanLevelCode]
			   ,[UserCreateID]
			   ,[UserUpdateID]
			   ,[InvalidReasonCode]
			   ,[ExtractDate] 
           
	FROM [dbo].[basIndividualPlan]
		inner join dbo.ScrubbingClaimIDs
			on dbo.ScrubbingClaimIDs.ClaimID = dbo.[basIndividualPlan].ClaimID
				and dbo.ScrubbingClaimIDs.mapJobID = @NewJobID

	where [dbo].[basIndividualPlan].mapJobID = @OldJobID
	and not exists (select *
					from dbo.[basIndividualPlan]
					where dbo.[basIndividualPlan].mapJobID = @NewJobID
					and [dbo].[basIndividualPlan].ClaimID = dbo.ScrubbingClaimIDs.IdentityID)                    				  
				  
	raiserror('INSERT INTO [dbo].[basIndividualPlan]',0,1) with nowait


	INSERT INTO [dbo].[basIndividualAgreement]
			   ([mapClientID]
			   ,[mapJobID]
			   ,[mapFileLoadLogID]
			   ,[ClaimID]
			   ,[BeginRowDate]
			   ,[EndRowDate]
			   ,[RowCreateDate]
			   ,[AdministrationAreaCode]
			   ,[UserCreateID]
			   ,[UserUpdateID]
			   ,[InvalidReasonCode]
			   ,[ClaimantCustomerID]
			   ,[IndividualCoverageSelectionDate]
			   ,[PolicyAutomatedSystemCode]
			   ,[CoverageAutomatedSystemCode]
			   ,[IndividualCoverageEffectiveDate]
			   ,[PolicyID]
			   ,[DivisionID]
			   ,[TemporaryInsuranceIndicatorCode]
			   ,[AntiSelectionIndicatorCode]
			   ,[IndividualCoverageTerminationDate]
			   ,[ReportLocationCustomerID]
			   ,[ReportLocationInternalSequenceID]
			   ,[ReportGroupID]
			   ,[PayGroupID]
			   ,[CCPBillControlIdentifier]
			   ,[CCPSectionNumberIdentifier]
			   ,[CCPIndividualAgreementIdentifier]
			   ,[CCPPortabilityIndicator]
			   ,[D_RNS]
			   ,[ExtractDate])

	SELECT 

				[mapClientID]
			   ,@NewJobID
			   ,[mapFileLoadLogID]
			   ,dbo.ScrubbingClaimIDs.IdentityID
			   ,[BeginRowDate]
			   ,[EndRowDate]
			   ,[RowCreateDate]
			   ,[AdministrationAreaCode]
			   ,[UserCreateID]
			   ,[UserUpdateID]
			   ,[InvalidReasonCode]
			   ,[ClaimantCustomerID]
			   ,[IndividualCoverageSelectionDate]
			   ,[PolicyAutomatedSystemCode]
			   ,[CoverageAutomatedSystemCode]
			   ,[IndividualCoverageEffectiveDate]
			   ,[PolicyID]
			   ,[DivisionID]
			   ,[TemporaryInsuranceIndicatorCode]
			   ,[AntiSelectionIndicatorCode]
			   ,[IndividualCoverageTerminationDate]
			   ,[ReportLocationCustomerID]
			   ,[ReportLocationInternalSequenceID]
			   ,[ReportGroupID]
			   ,[PayGroupID]
			   ,[CCPBillControlIdentifier]
			   ,[CCPSectionNumberIdentifier]
			   ,[CCPIndividualAgreementIdentifier]
			   ,[CCPPortabilityIndicator]
			   ,[D_RNS]
			   ,[ExtractDate] 
           
	FROM [dbo].[basIndividualAgreement]
		inner join dbo.ScrubbingClaimIDs
			on dbo.ScrubbingClaimIDs.ClaimID = dbo.[basIndividualAgreement].ClaimID
				and dbo.ScrubbingClaimIDs.mapJobID = @NewJobID

	where [dbo].[basIndividualAgreement].mapJobID = @OldJobID
	and not exists (select *
					from dbo.[basIndividualAgreement]
					where dbo.[basIndividualAgreement].mapJobID = @NewJobID
					and [dbo].[basIndividualAgreement].ClaimID = dbo.ScrubbingClaimIDs.IdentityID)  

	raiserror('INSERT INTO [dbo].[basIndividualAgreement]',0,1) with nowait

				
	INSERT INTO [dbo].[basComponentPayee]
			   ([mapClientID]
			   ,[mapJobID]
			   ,[mapFileLoadLogID]
			   ,[ClaimID]
			   ,[PaymentTypeCode]
			   ,[ComponentCode]
			   ,[BeginDate]
			   ,[SecondaryJurisdictionCode]
			   ,[PayeeCustomerID]
			   ,[PayeeInternalSequenceID]
			   ,[PayeeRecordCreateTimestamp]
			   ,[AssignorCustomerID]
			   ,[AssignorInternalSequenceID]
			   ,[BeginRowDate]
			   ,[EndRowDate]
			   ,[SecondaryJurisdictionTypeCode]
			   ,[EndDate]
			   ,[RowCreateDate]
			   ,[UserCreateID]
			   ,[UserUpdateID]
			   ,[ComponentAmount]
			   ,[ServiceTypeCode]
			   ,[AdvicetoPayServiceBenefitPercent]
			   ,[BatchProcessCode]
			   ,[PayeeCurrentStatusCode]
			   ,[DeleteDate]
			   ,[ExtractDate])	
		   
	SELECT		[mapClientID]
			   ,@NewJobID
			   ,[mapFileLoadLogID]
			   ,dbo.ScrubbingClaimIDs.IdentityID 
			   ,[PaymentTypeCode]
			   ,[ComponentCode]
			   ,[BeginDate]
			   ,[SecondaryJurisdictionCode]
			   ,[PayeeCustomerID]
			   ,[PayeeInternalSequenceID]
			   ,[PayeeRecordCreateTimestamp]
			   ,[AssignorCustomerID]
			   ,[AssignorInternalSequenceID]
			   ,[BeginRowDate]
			   ,[EndRowDate]
			   ,[SecondaryJurisdictionTypeCode]
			   ,[EndDate]
			   ,[RowCreateDate]
			   ,[UserCreateID]
			   ,[UserUpdateID]
			   ,[ComponentAmount]
			   ,[ServiceTypeCode]
			   ,[AdvicetoPayServiceBenefitPercent]
			   ,[BatchProcessCode]
			   ,[PayeeCurrentStatusCode]
			   ,[DeleteDate]
			   ,[ExtractDate]	   			
	FROM [dbo].[basComponentPayee]
		inner join dbo.ScrubbingClaimIDs
			on dbo.ScrubbingClaimIDs.ClaimID = dbo.[basComponentPayee].ClaimID
				and dbo.ScrubbingClaimIDs.mapJobID = @NewJobID

	where [dbo].[basComponentPayee].mapJobID = @OldJobID
	and not exists (select *
					from dbo.[basComponentPayee]
					where dbo.[basComponentPayee].mapJobID = @NewJobID
					and [dbo].[basComponentPayee].ClaimID = dbo.ScrubbingClaimIDs.IdentityID)  

	raiserror('INSERT INTO [dbo].[basComponentPayee]',0,1) with nowait


	INSERT INTO [dbo].[basComponentPayeeHst]
			   ([mapJobID]
			   ,[mapClientID]
			   ,[mapFileLoadLogID]
			   ,[ClaimID]
			   ,[PaymentTypeCode]
			   ,[ComponentCode]
			   ,[BeginDate]
			   ,[SecondaryJurisdictionCode]
			   ,[BeginRowDate]
			   ,[EndRowDate]
			   ,[HistoryRowCreateDate]
			   ,[SecondaryJurisdictionTypeCode]
			   ,[EndDate]
			   ,[RowCreateDate]
			   ,[UserCreateID]
			   ,[UserUpdateID]
			   ,[ComponentAmount]
			   ,[ServiceTypeCode]
			   ,[AdvicetoPayServiceBenefitPercent]
			   ,[PayeeCustomerID]
			   ,[PayeeInternalSequenceID]
			   ,[PayeeRecordCreateTimestamp]
			   ,[BatchProcessCode]
			   ,[AssignorCustomerID]
			   ,[AssignorInternalSequenceID]
			   ,[ExtractDate])

	SELECT		@NewJobID
			   ,[mapClientID]
			   ,[mapFileLoadLogID]
			   ,dbo.ScrubbingClaimIDs.IdentityID 
			   ,[PaymentTypeCode]
			   ,[ComponentCode]
			   ,[BeginDate]
			   ,[SecondaryJurisdictionCode]
			   ,[BeginRowDate]
			   ,[EndRowDate]
			   ,[HistoryRowCreateDate]
			   ,[SecondaryJurisdictionTypeCode]
			   ,[EndDate]
			   ,[RowCreateDate]
			   ,[UserCreateID]
			   ,[UserUpdateID]
			   ,[ComponentAmount]
			   ,[ServiceTypeCode]
			   ,[AdvicetoPayServiceBenefitPercent]
			   ,[PayeeCustomerID]
			   ,[PayeeInternalSequenceID]
			   ,[PayeeRecordCreateTimestamp]
			   ,[BatchProcessCode]
			   ,[AssignorCustomerID]
			   ,[AssignorInternalSequenceID]
			   ,[ExtractDate]

	FROM [dbo].[basComponentPayeeHst]
		inner join dbo.ScrubbingClaimIDs
			on dbo.ScrubbingClaimIDs.ClaimID = dbo.[basComponentPayeeHst].ClaimID
				and dbo.ScrubbingClaimIDs.mapJobID = @NewJobID

	where [dbo].[basComponentPayeeHst].mapJobID = @OldJobID
	and not exists (select *
					from dbo.[basComponentPayeeHst]
					where dbo.[basComponentPayeeHst].mapJobID = @NewJobID
					and [dbo].[basComponentPayeeHst].ClaimID = dbo.ScrubbingClaimIDs.IdentityID)  

	raiserror('INSERT INTO [dbo].[basComponentPayeeHst]',0,1) with nowait

	INSERT INTO [dbo].[basSTDClaimCoverage]
			   ([mapClientID]
			   ,[mapJobID]
			   ,[mapFileLoadLogID]
			   ,[ClaimID]
			   ,[BeginRowDate]
			   ,[EndRowDate]
			   ,[RowCreateDate]
			   ,[UserCreateID]
			   ,[UserUpdateID]
			   ,[InvalidReasonCode]
			   ,[ClaimantCustomerID]
			   ,[PlanEarningsAmount]
			   ,[EarningsFrequencyModeCode]
			   ,[EmployeeAlterTaxContributionPercent]
			   ,[EmployeeAlterTaxOverrideCode]
			   ,[PlanEliminationQuantity]
			   ,[PlanEliminationModeCode]
			   ,[PlanEliminationPeriodEndDate]
			   ,[DurationBasisCode]
			   ,[PlanMaximumDurationQuantity]
			   ,[PlanMaximumDurationModeCode]
			   ,[PlanMaximumDurationDate]
			   ,[PlanBasicBenefitAmount]
			   ,[PlanMinimumBenefitAmount]
			   ,[UserEliminationDayQuantity]
			   ,[UserEliminationPeriodEndDate]
			   ,[UserMaximumDurationQuantity]
			   ,[UserMaximumDurationModeCode]
			   ,[UserMaximumDurationDayQuantity]
			   ,[UserMaximumDurationDate]
			   ,[CGFSBenefitPercent]
			   ,[WorkWeekQuantity]
			   ,[MonthlyBasisCode]
			   ,[ClaimPayFrequencyCode]
			   ,[ExtractDate])

	SELECT		[mapClientID]
			   ,@NewJobID
			   ,[mapFileLoadLogID]
			   ,dbo.ScrubbingClaimIDs.IdentityID
			   ,[BeginRowDate]
			   ,[EndRowDate]
			   ,[RowCreateDate]
			   ,[UserCreateID]
			   ,[UserUpdateID]
			   ,[InvalidReasonCode]
			   ,[ClaimantCustomerID]
			   ,[PlanEarningsAmount]
			   ,[EarningsFrequencyModeCode]
			   ,[EmployeeAlterTaxContributionPercent]
			   ,[EmployeeAlterTaxOverrideCode]
			   ,[PlanEliminationQuantity]
			   ,[PlanEliminationModeCode]
			   ,[PlanEliminationPeriodEndDate]
			   ,[DurationBasisCode]
			   ,[PlanMaximumDurationQuantity]
			   ,[PlanMaximumDurationModeCode]
			   ,[PlanMaximumDurationDate]
			   ,[PlanBasicBenefitAmount]
			   ,[PlanMinimumBenefitAmount]
			   ,[UserEliminationDayQuantity]
			   ,[UserEliminationPeriodEndDate]
			   ,[UserMaximumDurationQuantity]
			   ,[UserMaximumDurationModeCode]
			   ,[UserMaximumDurationDayQuantity]
			   ,[UserMaximumDurationDate]
			   ,[CGFSBenefitPercent]
			   ,[WorkWeekQuantity]
			   ,[MonthlyBasisCode]
			   ,[ClaimPayFrequencyCode]
			   ,[ExtractDate]		  				 

	FROM [dbo].[basSTDClaimCoverage]
		inner join dbo.ScrubbingClaimIDs
			on dbo.ScrubbingClaimIDs.ClaimID = dbo.[basSTDClaimCoverage].ClaimID
				and dbo.ScrubbingClaimIDs.mapJobID = @NewJobID

	where [dbo].[basSTDClaimCoverage].mapJobID = @OldJobID
	and not exists (select *
					from dbo.[basSTDClaimCoverage]
					where dbo.[basSTDClaimCoverage].mapJobID = @NewJobID
					and [dbo].[basSTDClaimCoverage].ClaimID = dbo.ScrubbingClaimIDs.IdentityID)  

	raiserror('INSERT INTO [dbo].[basSTDClaimCoverage]',0,1) with nowait

	INSERT INTO [dbo].[basLTDClaimCoverage]
			   ([mapClientID]
			   ,[mapJobID]
			   ,[mapFileLoadLogID]
			   ,[ClaimID]
			   ,[BeginRowDate]
			   ,[EndRowDate]
			   ,[RowCreateDate]
			   ,[UserCreateID]
			   ,[UserUpdateID]
			   ,[InvalidReasonCode]
			   ,[ClaimantCustomerID]
			   ,[PlanEarningsAmount]
			   ,[EarningsFrequencyModeCode]
			   ,[RetirementPriorYearContributionAmount]
			   ,[EmployeeAlterTaxContributionPercent]
			   ,[EmployeeAlterTaxOverrideCode]
			   ,[PlanEliminationQuantity]
			   ,[PlanEliminationModeCode]
			   ,[PlanEliminationPeriodEndDate]
			   ,[PlanDefinitionDisabilityTransitionDate]
			   ,[PlanMaximumDurationQuantity]
			   ,[PlanMaximumDurationModeCode]
			   ,[PlanMaximumDurationDate]
			   ,[DurationBasisCode]
			   ,[MonthEndAdjustmentCode]
			   ,[InterimPlanDurationDate]
			   ,[PlanBasicBenefitAmount]
			   ,[PlanMinimumBenefitAmount]
			   ,[PlanPensionBenefitAmount]
			   ,[RiderTypeCode]
			   ,[UserMaximumDurationModeCode]
			   ,[UserEliminationDayQuantity]
			   ,[UserEliminationPeriodEndDate]
			   ,[UserDefinitionDisabilityTransitionDate]
			   ,[UserMaximumDurationQuantity]
			   ,[UserMaximumDurationDayQuantity]
			   ,[UserMaximumDurationDate]
			   ,[CGFSBenefitPercent]
			   ,[WorkWeekQuantity]
			   ,[MonthlyBasisCode]
			   ,[ClaimPayFrequencyCode]
			   ,[PlanDurationRemainderQuantity]
			   ,[PlanDurationRemainderModeCode]
			   ,[ExtractDate])

	SELECT		[mapClientID]
			   ,@NewJobID
			   ,[mapFileLoadLogID]
			   ,dbo.ScrubbingClaimIDs.IdentityID
			   ,[BeginRowDate]
			   ,[EndRowDate]
			   ,[RowCreateDate]
			   ,[UserCreateID]
			   ,[UserUpdateID]
			   ,[InvalidReasonCode]
			   ,[ClaimantCustomerID]
			   ,[PlanEarningsAmount]
			   ,[EarningsFrequencyModeCode]
			   ,[RetirementPriorYearContributionAmount]
			   ,[EmployeeAlterTaxContributionPercent]
			   ,[EmployeeAlterTaxOverrideCode]
			   ,[PlanEliminationQuantity]
			   ,[PlanEliminationModeCode]
			   ,[PlanEliminationPeriodEndDate]
			   ,[PlanDefinitionDisabilityTransitionDate]
			   ,[PlanMaximumDurationQuantity]
			   ,[PlanMaximumDurationModeCode]
			   ,[PlanMaximumDurationDate]
			   ,[DurationBasisCode]
			   ,[MonthEndAdjustmentCode]
			   ,[InterimPlanDurationDate]
			   ,[PlanBasicBenefitAmount]
			   ,[PlanMinimumBenefitAmount]
			   ,[PlanPensionBenefitAmount]
			   ,[RiderTypeCode]
			   ,[UserMaximumDurationModeCode]
			   ,[UserEliminationDayQuantity]
			   ,[UserEliminationPeriodEndDate]
			   ,[UserDefinitionDisabilityTransitionDate]
			   ,[UserMaximumDurationQuantity]
			   ,[UserMaximumDurationDayQuantity]
			   ,[UserMaximumDurationDate]
			   ,[CGFSBenefitPercent]
			   ,[WorkWeekQuantity]
			   ,[MonthlyBasisCode]
			   ,[ClaimPayFrequencyCode]
			   ,[PlanDurationRemainderQuantity]
			   ,[PlanDurationRemainderModeCode]
			   ,[ExtractDate]

	FROM [dbo].[basLTDClaimCoverage]
		inner join dbo.ScrubbingClaimIDs
			on dbo.ScrubbingClaimIDs.ClaimID = dbo.[basLTDClaimCoverage].ClaimID
				and dbo.ScrubbingClaimIDs.mapJobID = @NewJobID

	where [dbo].[basLTDClaimCoverage].mapJobID = @OldJobID
	and not exists (select *
					from dbo.[basLTDClaimCoverage]
					where dbo.[basLTDClaimCoverage].mapJobID = @NewJobID
					and [dbo].[basLTDClaimCoverage].ClaimID = dbo.ScrubbingClaimIDs.IdentityID)  

	raiserror('INSERT INTO [dbo].[basLTDClaimCoverage]',0,1) with nowait


	INSERT INTO [dbo].[basClaimDiagnosis]
			   ([mapClientID]
			   ,[mapJobID]
			   ,[mapFileLoadLogID]
			   ,[SourceClaimID]
			   ,[ClaimSourceSystemCode]
			   ,[ProductCode]
			   ,[DiagnosisSourceClaimID]
			   ,[DiagnosisSorceSystemCode]
			   ,[NavilinkClaimID]
			   ,[OriginalDiagnosisCode]
			   ,[OriginalDiagnosisTypeID]
			   ,[OriginalDiagnosisSystemCode]
			   ,[OriginalDianosisEffectiveDate]
			   ,[OriginalDiagnosisStatusCode]
			   ,[PrimaryDiagnosisCode]
			   ,[PrimaryDiagnosisTypeID]
			   ,[SecondaryDiagnosisCode]
			   ,[SecondaryDiagnosisTypeID]
			   ,[EventDiagnosisCode]
			   ,[EventDiagnosisTypeID]
			   ,[RowBeginDate]
			   ,[RowEndDate]
			   ,[AuditID])

	SELECT		[mapClientID]
			   ,@NewJobID
			   ,[mapFileLoadLogID]
			   ,[SourceClaimID]
			   ,[ClaimSourceSystemCode]
			   ,[ProductCode]
			   ,[DiagnosisSourceClaimID]
			   ,[DiagnosisSorceSystemCode]
			   ,[NavilinkClaimID]
			   ,[OriginalDiagnosisCode]
			   ,[OriginalDiagnosisTypeID]
			   ,[OriginalDiagnosisSystemCode]
			   ,[OriginalDianosisEffectiveDate]
			   ,[OriginalDiagnosisStatusCode]
			   ,[PrimaryDiagnosisCode]
			   ,[PrimaryDiagnosisTypeID]
			   ,[SecondaryDiagnosisCode]
			   ,[SecondaryDiagnosisTypeID]
			   ,[EventDiagnosisCode]
			   ,[EventDiagnosisTypeID]
			   ,[RowBeginDate]
			   ,[RowEndDate]
			   ,[AuditID]

	FROM [dbo].[basClaimDiagnosis]
		inner join dbo.ScrubbingClaimIDs
			on dbo.ScrubbingClaimIDs.ClaimID = dbo.[basClaimDiagnosis].[SourceClaimID]
				and dbo.ScrubbingClaimIDs.mapJobID = @NewJobID

	where [dbo].[basClaimDiagnosis].mapJobID = @OldJobID
	and not exists (select *
					from dbo.[basClaimDiagnosis]
					where dbo.[basClaimDiagnosis].mapJobID = @NewJobID
					and [dbo].[basClaimDiagnosis].[SourceClaimID] = dbo.ScrubbingClaimIDs.IdentityID) 	

	raiserror('INSERT INTO [dbo].[basClaimDiagnosis]',0,1) with nowait

INSERT INTO [dbo].[basComponentRefTable]
           ([mapClientID]
           ,[mapJobID]
           ,[mapFileLoadLogID]
           ,[ComponentCode]
           ,[BeginDate]
           ,[EndDate]
           ,[RowCreateDate]
           ,[UserCreateID]
           ,[RowUpdateDate]
           ,[UserUpdateID]
           ,[ComponentTypeCode]
           ,[ComponentDescription]
           ,[ComponentTaxableCode]
           ,[ComponentCategoryCode]
           ,[BasicBenefitIndicatorCode]
           ,[ComponentSequenceID]
           ,[ActivityLeadDayQuantity]
           ,[MinimumBenefitCalculationCode]
           ,[CPSComponentCode]
           ,[AgreementEditRequiredCode]
           ,[PensionBenefitIndicatorCode]
           ,[FinancialCategoryCode]
           ,[ComponentShortDescriptionText]
           ,[ComponentProrationBypassCode]
           ,[STDConvertCode]
           ,[TaxComponentIndicatorCode]
           ,[FirstAdministrationAreaCode]
           ,[SecondAdministrationAreaCode]
           ,[ThirdAdministrationAreaCode]
           ,[FourthAdministrationAreaCode]
           ,[FifthAdministrationAreaCode]
           ,[EmployerReimbursementComponentCode]
           ,[ClaimTypeCode]
           ,[ClaimTypeSecondLevelCode]
           ,[ComponentGULIndicatorCode]
           ,[ComponentFrequencyModeCode]
           ,[DeathDateRequiredCode]
           ,[SystemGeneratedCode]
           ,[InterestComponentIndicatorCode]
           ,[InterestComponentAllowedCode]
           ,[InterestCalculationTypeCode]
           ,[BasicAdditionComponentIndicatorCode]
           ,[ClaimantRelationshipEditAttributeCode]
           ,[ProductEditAttributeCode]
           ,[ClaimAccumulatorTypeCode]
           ,[PlanLevelAccumulatorEditCode]
           ,[ProductAccumulatorEditCode]
           ,[SupplementalComponentIndicatorCode]
           ,[ExcessComponentIndicatorCode]
           ,[EOBTextID]
           ,[ComponentDeathDateEditCode])
SELECT [mapClientID]
      ,@NewJobID
      ,[mapFileLoadLogID]
      ,[ComponentCode]
      ,[BeginDate]
      ,[EndDate]
      ,[RowCreateDate]
      ,[UserCreateID]
      ,[RowUpdateDate]
      ,[UserUpdateID]
      ,[ComponentTypeCode]
      ,[ComponentDescription]
      ,[ComponentTaxableCode]
      ,[ComponentCategoryCode]
      ,[BasicBenefitIndicatorCode]
      ,[ComponentSequenceID]
      ,[ActivityLeadDayQuantity]
      ,[MinimumBenefitCalculationCode]
      ,[CPSComponentCode]
      ,[AgreementEditRequiredCode]
      ,[PensionBenefitIndicatorCode]
      ,[FinancialCategoryCode]
      ,[ComponentShortDescriptionText]
      ,[ComponentProrationBypassCode]
      ,[STDConvertCode]
      ,[TaxComponentIndicatorCode]
      ,[FirstAdministrationAreaCode]
      ,[SecondAdministrationAreaCode]
      ,[ThirdAdministrationAreaCode]
      ,[FourthAdministrationAreaCode]
      ,[FifthAdministrationAreaCode]
      ,[EmployerReimbursementComponentCode]
      ,[ClaimTypeCode]
      ,[ClaimTypeSecondLevelCode]
      ,[ComponentGULIndicatorCode]
      ,[ComponentFrequencyModeCode]
      ,[DeathDateRequiredCode]
      ,[SystemGeneratedCode]
      ,[InterestComponentIndicatorCode]
      ,[InterestComponentAllowedCode]
      ,[InterestCalculationTypeCode]
      ,[BasicAdditionComponentIndicatorCode]
      ,[ClaimantRelationshipEditAttributeCode]
      ,[ProductEditAttributeCode]
      ,[ClaimAccumulatorTypeCode]
      ,[PlanLevelAccumulatorEditCode]
      ,[ProductAccumulatorEditCode]
      ,[SupplementalComponentIndicatorCode]
      ,[ExcessComponentIndicatorCode]
      ,[EOBTextID]
      ,[ComponentDeathDateEditCode]
  FROM [dbo].[basComponentRefTable]
	where [dbo].[basComponentRefTable].mapJobID = @OldJobID
	  and not exists (select *
					  from dbo.[basComponentRefTable] crt
					  where crt.mapJobID = @NewJobID
							and dbo.[basComponentRefTable].mapFileLoadLogID = crt.mapFileLoadLogID
					  ) 

	raiserror('INSERT INTO [dbo].[basComponentRefTable]',0,1) with nowait


	--insert into dbo.ScrubbingPIIDetails
	--select distinct @NewJobID,
	--	[TaxpayerIdentifier],
	--	null,
	--	[dbo].[dwMapRecord8].LastName,
	--	null
	--from dbo.[dwMapRecord8]
	--where mapjobid = @OldJobID	
	--and not exists (select *
	--				from dbo.ScrubbingPIIDetails
	--				where dbo.ScrubbingPIIDetails.OriginalTaxPayerID = dbo.[dwMapRecord8].[TaxpayerIdentifier]
	--					and dbo.ScrubbingPIIDetails.mapJobID = @NewJobID)

	--raiserror('insert into dbo.ScrubbingPIIDetails',0,1) with nowait


	--update dbo.ScrubbingPIIDetails
	--	set ScrubbedTaxPayerID = char(IdentityID / power(10,8) % 10 + 48) +
	--		char(IdentityID / power(10,7) % 10 + 48) +
	--		char(IdentityID / power(10,6) % 10 + 48) +
	--		char(IdentityID / power(10,5) % 10 + 48) +
	--		char(IdentityID / power(10,4) % 10 + 48) +
	--		char(IdentityID / power(10,3) % 10 + 48) +
	--		char(IdentityID / power(10,2) % 10 + 48) +
	--		char(IdentityID / 10 % 10 + 48) +
	--		char(IdentityID % 10 + 48),
	--	ScrubbedLastName = char(IdentityID / power(26,5) % 26 + 65) +
	--		char(IdentityID / power(26,4) % 26 + 65) +
	--		char(IdentityID / power(26,3) % 26 + 65) +
	--		char(IdentityID / power(26,2) % 26 + 65) +
	--		char(IdentityID / 26 % 26 + 65) +
	--		char(IdentityID % 26 + 65)
	--where mapJobID = @NewJobID
	--and ScrubbedTaxPayerID is null

	--raiserror('update dbo.ScrubbingPIIDetails',0,1) with nowait

	----update dbo.ScrubbingPIIDetails
	----	set OriginalLastName = [dbo].[dwMapRecord8].LastName
	----from dbo.ScrubbingPIIDetails
	----	inner join dbo.[dwMapRecord8]
	----		on dbo.[dwMapRecord8].mapJobID = @OldJobID
	----			and dbo.[dwMapRecord8].[TaxpayerIdentifier] = dbo.ScrubbingPIIDetails.OriginalTaxPayerID
	----where dbo.ScrubbingPIIDetails.mapJobID = @NewJobID
	----and OriginalLastName is null

	----raiserror('update dbo.ScrubbingPIIDetails',0,1) with nowait

	--INSERT INTO [dbo].[dwMapRecord8]
	--		   ([mapDataChangeDate]
	--		   ,[mapJobID]
	--		   ,[mapJobRunLogID]
	--		   ,[mapDirectionFlag]
	--		   ,[mapSystemID]
	--		   ,[mapClientID]
	--		   ,[mapRecordType]
	--		   ,[mapActionCode]
	--		   ,[mapErrorCode]
	--		   ,[CustomerIdentifier]
	--		   ,[EmployeeIdentifier]
	--		   ,[CompanyCode]
	--		   ,[RowBeginDate]
	--		   ,[RowBeginTime]
	--		   ,[AccountingCode]
	--		   ,[AccountingDescriptionText]
	--		   ,[AverageMICPEarningsAmount]
	--		   ,[BillingPropertyIdentifier]
	--		   ,[ChoiceCode]
	--		   ,[CommissionIndicator]
	--		   ,[ComponentCode]
	--		   ,[CostCenterCode]
	--		   ,[DepartmentLocationText]
	--		   ,[DivisionIdentifier]
	--		   ,[DivisionName]
	--		   ,[EmployeeTypeCode]
	--		   ,[EthnicGroupCode]
	--		   ,[FullTimePartTimeCode]
	--		   ,[FunctionalAreaDescriptionText]
	--		   ,[GradeCode]
	--		   ,[GrossBenefitAmount]
	--		   ,[HighestEducationLevelCode]
	--		   ,[HumanResourcesGeographicLocationCode]
	--		   ,[HumanResourcesRepName]
	--		   ,[LastIncreaseDate]
	--		   ,[LobIdentifier]
	--		   ,[LocationCode]
	--		   ,[ManagerElectronicAddressText]
	--		   ,[ManagerIdentifier]
	--		   ,[ManagerName]
	--		   ,[ManagerPhoneNumberText]
	--		   ,[NetPayableAmount]
	--		   ,[OccupationCode]
	--		   ,[OrganizationGroupIdentifier]
	--		   ,[PayFrequencyCode]
	--		   ,[PayGroupIdentifier]
	--		   ,[PhoneNumberText]
	--		   ,[PayrollEmployeeIdentifier]
	--		   ,[PlanCode]
	--		   ,[PositionEntryCode]
	--		   ,[ProfessionalExperienceDate]
	--		   ,[SectorCode]
	--		   ,[SubscriberIdentifier]
	--		   ,[SupervisorIdentifier]
	--		   ,[TaxLocationDescriptionText]
	--		   ,[TerminationCode]
	--		   ,[TerminationDescriptionText]
	--		   ,[WagePeriodIdentifier]
	--		   ,[WageRate]
	--		   ,[WalkerFunctionalAreaAddress]
	--		   ,[WBSCode]
	--		   ,[WorkersCompensationLocationCode]
	--		   ,[DepartmentDescriptionText]
	--		   ,[DivisionCode]
	--		   ,[JobCode]
	--		   ,[JobDescriptionText]
	--		   ,[WarehouseActionCode]
	--		   ,[WarehouseCurrentRowIndicator]
	--		   ,[WarehouseLoadTimestamp]
	--		   ,[AccidentStateCode]
	--		   ,[CaseNumberIdentifier]
	--		   ,[DiagnosisConditionDescriptionText]
	--		   ,[ElectronicAddressText]
	--		   ,[FacilityCode]
	--		   ,[FaxNumberText]
	--		   ,[FirstOfficeVisitDate]
	--		   ,[HomePhoneNumberText]
	--		   ,[LastHireDate]
	--		   ,[LastWorkedDate]
	--		   ,[LeaveStartDate]
	--		   ,[MedicalCategoryDescriptionText]
	--		   ,[MiddleInitialName]
	--		   ,[NextTreatmentDate]
	--		   ,[ProviderCityName]
	--		   ,[ProviderFaxNumberText]
	--		   ,[ProviderFirstGivenName]
	--		   ,[ProviderLastName]
	--		   ,[ProviderMiddleInitialName]
	--		   ,[ProviderPhoneNumberText]
	--		   ,[ProviderPostalCode]
	--		   ,[ProviderStateCode]
	--		   ,[SupervisorName]
	--		   ,[SupervisorPhoneNumberText]
	--		   ,[TaxpayerIdentifier]
	--		   ,[TaxpayerTypeCode]
	--		   ,[WorkPhoneNumberText]
	--		   ,[WorkedHoursQuantity]
	--		   ,[AnnualSalaryAmount]
	--		   ,[CityName]
	--		   ,[EmployeeAdjustedHireDate]
	--		   ,[EmployeeBirthDate]
	--		   ,[EmployeeGenderCode]
	--		   ,[EmployeeOriginalHireDate]
	--		   ,[EmployeeStatusCode]
	--		   ,[FirstGivenName]
	--		   ,[FirstLineAddress]
	--		   ,[LastName]
	--		   ,[LastPayIncreaseDate]
	--		   ,[MaritalStatusCode]
	--		   ,[MedicalPlanCode]
	--		   ,[OriginalBenefitDate]
	--		   ,[PayRate]
	--		   ,[PostalCode]
	--		   ,[SalaryClassIdentifier]
	--		   ,[SecondLineAddress]
	--		   ,[StateCode]
	--		   ,[STDPlanCode]
	--		   ,[STDStartDate]
	--		   ,[WorkStateCode]
	--		   ,[FICATaxableIdentifier]
	--		   ,[FullTimeEquivalentQuantity]
	--		   ,[HighCompensationIndicator]
	--		   ,[DepartmentCode]
	--		   ,[ProcessLevelCode]
	--		   ,[FTE])
	--	 SELECT
	--		   [mapDataChangeDate]
	--		   ,@NewJobID
	--		   ,[mapJobRunLogID]
	--		   ,[mapDirectionFlag]
	--		   ,[mapSystemID]
	--		   ,[mapClientID]
	--		   ,[mapRecordType]
	--		   ,[mapActionCode]
	--		   ,[mapErrorCode]
	--		   ,[CustomerIdentifier]
	--		   ,[EmployeeIdentifier]
	--		   ,[CompanyCode]
	--		   ,[RowBeginDate]
	--		   ,[RowBeginTime]
	--		   ,[AccountingCode]
	--		   ,[AccountingDescriptionText]
	--		   ,[AverageMICPEarningsAmount]
	--		   ,[BillingPropertyIdentifier]
	--		   ,[ChoiceCode]
	--		   ,[CommissionIndicator]
	--		   ,[ComponentCode]
	--		   ,[CostCenterCode]
	--		   ,[DepartmentLocationText]
	--		   ,[DivisionIdentifier]
	--		   ,[DivisionName]
	--		   ,[EmployeeTypeCode]
	--		   ,[EthnicGroupCode]
	--		   ,[FullTimePartTimeCode]
	--		   ,[FunctionalAreaDescriptionText]
	--		   ,[GradeCode]
	--		   ,[GrossBenefitAmount]
	--		   ,[HighestEducationLevelCode]
	--		   ,[HumanResourcesGeographicLocationCode]
	--		   ,[HumanResourcesRepName]
	--		   ,[LastIncreaseDate]
	--		   ,[LobIdentifier]
	--		   ,[LocationCode]
	--		   ,[ManagerElectronicAddressText]
	--		   ,[ManagerIdentifier]
	--		   ,[ManagerName]
	--		   ,[ManagerPhoneNumberText]
	--		   ,[NetPayableAmount]
	--		   ,[OccupationCode]
	--		   ,[OrganizationGroupIdentifier]
	--		   ,[PayFrequencyCode]
	--		   ,[PayGroupIdentifier]
	--		   ,[PhoneNumberText]
	--		   ,[PayrollEmployeeIdentifier]
	--		   ,[PlanCode]
	--		   ,[PositionEntryCode]
	--		   ,[ProfessionalExperienceDate]
	--		   ,[SectorCode]
	--		   ,[SubscriberIdentifier]
	--		   ,[SupervisorIdentifier]
	--		   ,[TaxLocationDescriptionText]
	--		   ,[TerminationCode]
	--		   ,[TerminationDescriptionText]
	--		   ,[WagePeriodIdentifier]
	--		   ,[WageRate]
	--		   ,[WalkerFunctionalAreaAddress]
	--		   ,[WBSCode]
	--		   ,[WorkersCompensationLocationCode]
	--		   ,[DepartmentDescriptionText]
	--		   ,[DivisionCode]
	--		   ,[JobCode]
	--		   ,[JobDescriptionText]
	--		   ,[WarehouseActionCode]
	--		   ,[WarehouseCurrentRowIndicator]
	--		   ,[WarehouseLoadTimestamp]
	--		   ,[AccidentStateCode]
	--		   ,[CaseNumberIdentifier]
	--		   ,[DiagnosisConditionDescriptionText]
	--		   ,[ElectronicAddressText]
	--		   ,[FacilityCode]
	--		   ,[FaxNumberText]
	--		   ,[FirstOfficeVisitDate]
	--		   ,[HomePhoneNumberText]
	--		   ,[LastHireDate]
	--		   ,[LastWorkedDate]
	--		   ,[LeaveStartDate]
	--		   ,[MedicalCategoryDescriptionText]
	--		   ,[MiddleInitialName]
	--		   ,[NextTreatmentDate]
	--		   ,[ProviderCityName]
	--		   ,[ProviderFaxNumberText]
	--		   ,[ProviderFirstGivenName]
	--		   ,[ProviderLastName]
	--		   ,[ProviderMiddleInitialName]
	--		   ,[ProviderPhoneNumberText]
	--		   ,[ProviderPostalCode]
	--		   ,[ProviderStateCode]
	--		   ,[SupervisorName]
	--		   ,[SupervisorPhoneNumberText]
	--		   ,dbo.ScrubbingPIIDetails.ScrubbedTaxPayerID
	--		   ,[TaxpayerTypeCode]
	--		   ,[WorkPhoneNumberText]
	--		   ,[WorkedHoursQuantity]
	--		   ,[AnnualSalaryAmount]
	--		   ,[CityName]
	--		   ,[EmployeeAdjustedHireDate]
	--		   ,[EmployeeBirthDate]
	--		   ,[EmployeeGenderCode]
	--		   ,[EmployeeOriginalHireDate]
	--		   ,[EmployeeStatusCode]
	--		   ,[FirstGivenName]
	--		   ,[FirstLineAddress]
	--		   ,case
	--			when [dbo].[dwMapRecord8].LastName is not null
	--				then dbo.ScrubbingPIIDetails.ScrubbedLastName 
	--			end
	--		   ,[LastPayIncreaseDate]
	--		   ,[MaritalStatusCode]
	--		   ,[MedicalPlanCode]
	--		   ,[OriginalBenefitDate]
	--		   ,[PayRate]
	--		   ,[PostalCode]
	--		   ,[SalaryClassIdentifier]
	--		   ,[SecondLineAddress]
	--		   ,[StateCode]
	--		   ,[STDPlanCode]
	--		   ,[STDStartDate]
	--		   ,[WorkStateCode]
	--		   ,[FICATaxableIdentifier]
	--		   ,[FullTimeEquivalentQuantity]
	--		   ,[HighCompensationIndicator]
	--		   ,[DepartmentCode]
	--		   ,[ProcessLevelCode]
	--		   ,[FTE]
           
	-- FROM [dbo].[dwMapRecord8]  
	-- inner join dbo.ScrubbingPIIDetails  
	--  on [dbo].[dwMapRecord8].TaxpayerIdentifier = dbo.ScrubbingPIIDetails.OriginalTaxPayerID 
	--   and [dbo].ScrubbingPIIDetails.mapJobID = @NewJobID  
	--where [dbo].[dwMapRecord8].mapJobID = @OldJobID
	--and not exists (select *  
	--	from dbo.[dwMapRecord8]  
	--	where dbo.[dwMapRecord8].mapJobID = @NewJobID  
	--	and [dbo].[dwMapRecord8].TaxpayerIdentifier = dbo.ScrubbingPIIDetails.ScrubbedTaxPayerID)         

	--raiserror('INSERT INTO [dbo].[dwMapRecord8]',0,1) with nowait


	drop table #FileLoadLogIDsMissing
	drop table #FileLoadLogIDsNoLongerInSource

--commit transaction

						            
GO

dba.stagetodbo

GO
