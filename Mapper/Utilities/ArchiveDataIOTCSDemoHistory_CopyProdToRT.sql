create procedure stage.ArchiveDataIOTCSDemoHistory_CopyProdToRT @mapJobID int as

set nocount on

declare @IndexID int
declare @maxIndexID int
declare @currentmapJobRunLogID int

create table #RunLogIDs
(
	IdentityID	int identity(1,1),
	mapJobRunLogID	int
)


CREATE TABLE #ArchiveDataIOTCSDemoHistory(
	[mapRecordID] [bigint] IDENTITY(1,1) NOT NULL,
	[mapArchiveBeginDate] [smalldatetime] NULL,
	[mapArchiveEndDate] [smalldatetime] NULL,
	--[mapDataChangeDate] [dbo].[RecordChangeDate] NOT NULL,
	[mapJobID] [int] NOT NULL,
	[mapJobRunLogID] [int] NOT NULL,
	[mapDirectionFlag] [int] NOT NULL,
	[mapSystemID] [int] NOT NULL,
	[mapClientID] [int] NOT NULL,
	[mapRecordType] [varchar](10) NULL,
	[mapActionCode] [varchar](10) NULL,
	[mapErrorCode] [int] NULL,
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[RecordType] [varchar](10) NOT NULL,
	[CustomerNumber] [varchar](25) NULL,
	[EmployeeID] [varchar](25) NULL,
	[EmployeeIDType] [varchar](25) NULL,
	[EmployeeFirstName] [varchar](50) NULL,
	[EmployeeMiddleName] [varchar](50) NULL,
	[EmployeeLastName] [varchar](50) NULL,
	[StreetAddress1] [varchar](50) NULL,
	[StreetAddress2] [varchar](50) NULL,
	[StreetAddress3] [varchar](50) NULL,
	[City] [varchar](50) NULL,
	[ResidenceStateProvince] [varchar](25) NULL,
	[PostalCode] [varchar](15) NULL,
	[CountryCode] [varchar](50) NULL,
	[WorkStateProvince] [varchar](25) NULL,
	[DateofBirth] [varchar](25) NULL,
	[Gender] [varchar](25) NULL,
	[MaritalStatus] [varchar](25) NULL,
	[Occupation] [varchar](100) NULL,
	[HireDate] [varchar](25) NULL,
	[EmploymentTerminationDate] [varchar](25) NULL,
	[EmploymentStatus] [varchar](25) NULL,
	[WeeklyScheduledWorkHours] [varchar](15) NULL,
	[DateofLastSalaryChange] [varchar](25) NULL,
	[AccommodatesRestrictions] [varchar](5) NULL,
	[SickPayHours] [varchar](25) NULL,
	[EmployeeTaxpayerID] [varchar](25) NULL,
	[OriginalHireDate] [varchar](25) NULL,
	[Filler29] [varchar](25) NULL
) 

CREATE TABLE #OriginalArchiveDataIOTCSDemoHistory(
	[mapRecordID] [bigint] IDENTITY(1,1) NOT NULL,
	[mapArchiveBeginDate] [smalldatetime] NULL,
	[mapArchiveEndDate] [smalldatetime] NULL,
	--[mapDataChangeDate] [dbo].[RecordChangeDate] NOT NULL,
	[mapJobID] [int] NOT NULL,
	[mapJobRunLogID] [int] NOT NULL,
	[mapDirectionFlag] [int] NOT NULL,
	[mapSystemID] [int] NOT NULL,
	[mapClientID] [int] NOT NULL,
	[mapRecordType] [varchar](10) NULL,
	[mapActionCode] [varchar](10) NULL,
	[mapErrorCode] [int] NULL,
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[RecordType] [varchar](10) NOT NULL,
	[CustomerNumber] [varchar](25) NULL,
	[EmployeeID] [varchar](25) NULL,
	[EmployeeIDType] [varchar](25) NULL,
	[EmployeeFirstName] [varchar](50) NULL,
	[EmployeeMiddleName] [varchar](50) NULL,
	[EmployeeLastName] [varchar](50) NULL,
	[StreetAddress1] [varchar](50) NULL,
	[StreetAddress2] [varchar](50) NULL,
	[StreetAddress3] [varchar](50) NULL,
	[City] [varchar](50) NULL,
	[ResidenceStateProvince] [varchar](25) NULL,
	[PostalCode] [varchar](15) NULL,
	[CountryCode] [varchar](50) NULL,
	[WorkStateProvince] [varchar](25) NULL,
	[DateofBirth] [varchar](25) NULL,
	[Gender] [varchar](25) NULL,
	[MaritalStatus] [varchar](25) NULL,
	[Occupation] [varchar](100) NULL,
	[HireDate] [varchar](25) NULL,
	[EmploymentTerminationDate] [varchar](25) NULL,
	[EmploymentStatus] [varchar](25) NULL,
	[WeeklyScheduledWorkHours] [varchar](15) NULL,
	[DateofLastSalaryChange] [varchar](25) NULL,
	[AccommodatesRestrictions] [varchar](5) NULL,
	[SickPayHours] [varchar](25) NULL,
	[EmployeeTaxpayerID] [varchar](25) NULL,
	[OriginalHireDate] [varchar](25) NULL,
	[Filler29] [varchar](25) NULL
) 

delete
from mapper_rt.[dbo].ArchiveDataIOTCSDemoHistory
where mapjobid = @mapJobID

INSERT INTO #OriginalArchiveDataIOTCSDemoHistory
           ([mapArchiveBeginDate]
           ,[mapArchiveEndDate]
--           ,[mapDataChangeDate]
           ,[mapJobID]
           ,[mapJobRunLogID]
           ,[mapDirectionFlag]
           ,[mapSystemID]
           ,[mapClientID]
           ,[mapRecordType]
           ,[mapActionCode]
           ,[mapErrorCode]
           ,[mapArchiveBeginLogID]
           ,[mapArchiveEndLogID]
           ,[mapArchiveDeleteLogID]
           ,[mapArchiveIsCurrent]
           ,[mapArchiveIsDeleted]
           ,[RecordType]
           ,[CustomerNumber]
           ,[EmployeeID]
           ,[EmployeeIDType]
           ,[EmployeeFirstName]
           ,[EmployeeMiddleName]
           ,[EmployeeLastName]
           ,[StreetAddress1]
           ,[StreetAddress2]
           ,[StreetAddress3]
           ,[City]
           ,[ResidenceStateProvince]
           ,[PostalCode]
           ,[CountryCode]
           ,[WorkStateProvince]
           ,[DateofBirth]
           ,[Gender]
           ,[MaritalStatus]
           ,[Occupation]
           ,[HireDate]
           ,[EmploymentTerminationDate]
           ,[EmploymentStatus]
           ,[WeeklyScheduledWorkHours]
           ,[DateofLastSalaryChange]
           ,[AccommodatesRestrictions]
           ,[SickPayHours]
           ,[EmployeeTaxpayerID]
           ,[OriginalHireDate]
           ,[Filler29])

SELECT [mapArchiveBeginDate]
      ,[mapArchiveEndDate]
--      ,[mapDataChangeDate]
      ,[mapJobID]
      ,[mapJobRunLogID]
      ,[mapDirectionFlag]
      ,[mapSystemID]
      ,[mapClientID]
      ,[mapRecordType]
      ,[mapActionCode]
      ,[mapErrorCode]
      ,[mapArchiveBeginLogID]
      ,[mapArchiveEndLogID]
      ,[mapArchiveDeleteLogID]
      ,[mapArchiveIsCurrent]
      ,[mapArchiveIsDeleted]
      ,[RecordType]
      ,[CustomerNumber]
      ,[EmployeeID]
      ,[EmployeeIDType]
      ,[EmployeeFirstName]
      ,[EmployeeMiddleName]
      ,[EmployeeLastName]
      ,[StreetAddress1]
      ,[StreetAddress2]
      ,[StreetAddress3]
      ,[City]
      ,[ResidenceStateProvince]
      ,[PostalCode]
      ,[CountryCode]
      ,[WorkStateProvince]
      ,[DateofBirth]
      ,[Gender]
      ,[MaritalStatus]
      ,[Occupation]
      ,[HireDate]
      ,[EmploymentTerminationDate]
      ,[EmploymentStatus]
      ,[WeeklyScheduledWorkHours]
      ,[DateofLastSalaryChange]
      ,[AccommodatesRestrictions]
      ,[SickPayHours]
      ,[EmployeeTaxpayerID]
      ,[OriginalHireDate]
      ,[Filler29]
  FROM mapperp.[dbo].[ArchiveDataIOTCSDemoHistory] h
	where mapjobid = @mapJobID


insert into #RunLogIDs
select distinct mapFileLoadLogID
from mapperp.dbo.[mapJobsLog]
where mapjobsid = @mapJobID
and mapFileLoadLogID is not null
order by mapFileLoadLogID

create index ix_RunLogIDs_mapJobRunLogID on #RunLogIDs (mapJobRunLogID)


select distinct mapJobRunLogID
from #OriginalArchiveDataIOTCSDemoHistory
order by mapJobRunLogID


select @indexID = 1
select @maxIndexID = max(IdentityID)
from #RunLogIDs


while @IndexID <= @maxIndexID
begin

	select @currentmapJobRunLogID = mapJobRunLogID
	from #RunLogIDs
	where IdentityID = @IndexID



	INSERT INTO #ArchiveDataIOTCSDemoHistory
			   ([mapArchiveBeginDate]
			   ,[mapArchiveEndDate]
	--           ,[mapDataChangeDate]
			   ,[mapJobID]
			   ,[mapJobRunLogID]
			   ,[mapDirectionFlag]
			   ,[mapSystemID]
			   ,[mapClientID]
			   ,[mapRecordType]
			   ,[mapActionCode]
			   ,[mapErrorCode]
			   ,[mapArchiveBeginLogID]
			   ,[mapArchiveEndLogID]
			   ,[mapArchiveDeleteLogID]
			   ,[mapArchiveIsCurrent]
			   ,[mapArchiveIsDeleted]
			   ,[RecordType]
			   ,[CustomerNumber]
			   ,[EmployeeID]
			   ,[EmployeeIDType]
			   ,[EmployeeFirstName]
			   ,[EmployeeMiddleName]
			   ,[EmployeeLastName]
			   ,[StreetAddress1]
			   ,[StreetAddress2]
			   ,[StreetAddress3]
			   ,[City]
			   ,[ResidenceStateProvince]
			   ,[PostalCode]
			   ,[CountryCode]
			   ,[WorkStateProvince]
			   ,[DateofBirth]
			   ,[Gender]
			   ,[MaritalStatus]
			   ,[Occupation]
			   ,[HireDate]
			   ,[EmploymentTerminationDate]
			   ,[EmploymentStatus]
			   ,[WeeklyScheduledWorkHours]
			   ,[DateofLastSalaryChange]
			   ,[AccommodatesRestrictions]
			   ,[SickPayHours]
			   ,[EmployeeTaxpayerID]
			   ,[OriginalHireDate]
			   ,[Filler29])

	SELECT [mapArchiveBeginDate]
		  ,[mapArchiveEndDate]
	--      ,[mapDataChangeDate]
		  ,[mapJobID]
		  ,rCurrent.IdentityID
		  ,[mapDirectionFlag]
		  ,[mapSystemID]
		  ,[mapClientID]
		  ,[mapRecordType]
		  ,[mapActionCode]
		  ,[mapErrorCode]
			  ,rBegin.IdentityID
			  ,isnull(rEnd.IdentityID,-1)
			  ,rDelete.IdentityID
		  ,[mapArchiveIsCurrent]
		  ,[mapArchiveIsDeleted]
		  ,[RecordType]
		  ,[CustomerNumber]
		  ,[EmployeeID]
		  ,[EmployeeIDType]
		  ,[EmployeeFirstName]
		  ,[EmployeeMiddleName]
		  ,[EmployeeLastName]
		  ,[StreetAddress1]
		  ,[StreetAddress2]
		  ,[StreetAddress3]
		  ,[City]
		  ,[ResidenceStateProvince]
		  ,[PostalCode]
		  ,[CountryCode]
		  ,[WorkStateProvince]
		  ,[DateofBirth]
		  ,[Gender]
		  ,[MaritalStatus]
		  ,[Occupation]
		  ,[HireDate]
		  ,[EmploymentTerminationDate]
		  ,[EmploymentStatus]
		  ,[WeeklyScheduledWorkHours]
		  ,[DateofLastSalaryChange]
		  ,[AccommodatesRestrictions]
		  ,[SickPayHours]
		  ,[EmployeeTaxpayerID]
		  ,[OriginalHireDate]
		  ,[Filler29]
		  FROM #OriginalArchiveDataIOTCSDemoHistory h
			left join #RunLogIDs rCurrent
				on h.mapJobRunLogID = rCurrent.mapJobRunLogID
			left join #RunLogIDs rBegin
				on h.mapArchiveBeginLogID = rBegin.mapJobRunLogID
			left join #RunLogIDs rEnd
				on h.mapArchiveEndLogID = rEnd.mapJobRunLogID
			left join #RunLogIDs rDelete
				on h.mapArchiveDeleteLogID = rDelete.mapJobRunLogID
			where h.mapjobid = @mapJobID
			and h.mapJobRunLogID = @currentmapJobRunLogID


	


	select @indexID = @indexID + 1
end


delete
from mapper_rt.[dbo].[mapJobsLog]
where mapJobsID = @mapJobID
and [mapFileLoadLogID] < 10000

INSERT INTO mapper_rt.[dbo].[mapJobsLog]
           ([mapJobsID]
           ,[RunID]
           ,[TestMode]
           ,[NextYearMode]
           ,[OutboundChangesOnly]
           ,[AuditMode]
           ,[SourceServerAddressID]
           ,[DestServerAddressID]
           ,[mapFileLoadLogID]
           ,[ProcessOrder]
           ,[mapFunctionsID]
           ,[ProcessDescription]
           ,[ErrorCode]
           ,[ErrorDescription]
           ,[Status]
           ,[TickCount]
           ,[DataChangeDate]
           ,[mapJobsQueueID])
SELECT [mapJobsID]
      ,[RunID]
      ,[TestMode]
      ,[NextYearMode]
      ,[OutboundChangesOnly]
      ,[AuditMode]
      ,[SourceServerAddressID]
      ,[DestServerAddressID]
      ,#RunLogIDs.IdentityID
      ,[ProcessOrder]
      ,[mapFunctionsID]
      ,[ProcessDescription]
      ,[ErrorCode]
      ,[ErrorDescription]
      ,[Status]
      ,[TickCount]
      ,[DataChangeDate]
      ,[mapJobsQueueID]
  FROM mapperp.[dbo].[mapJobsLog]
	inner join #RunLogIDs
		on mapperp.[dbo].[mapJobsLog].[mapFileLoadLogID] = #RunLogIDs.mapJobRunLogID
  where mapjobsid = @mapJobID




	INSERT INTO mapper_rt.[dbo].[ArchiveDataIOTCSDemoHistory]
           ([mapArchiveBeginDate]
           ,[mapArchiveEndDate]
--           ,[mapDataChangeDate]
           ,[mapJobID]
           ,[mapJobRunLogID]
           ,[mapDirectionFlag]
           ,[mapSystemID]
           ,[mapClientID]
           ,[mapRecordType]
           ,[mapActionCode]
           ,[mapErrorCode]
           ,[mapArchiveBeginLogID]
           ,[mapArchiveEndLogID]
           ,[mapArchiveDeleteLogID]
           ,[mapArchiveIsCurrent]
           ,[mapArchiveIsDeleted]
           ,[RecordType]
           ,[CustomerNumber]
           ,[EmployeeID]
           ,[EmployeeIDType]
           ,[EmployeeFirstName]
           ,[EmployeeMiddleName]
           ,[EmployeeLastName]
           ,[StreetAddress1]
           ,[StreetAddress2]
           ,[StreetAddress3]
           ,[City]
           ,[ResidenceStateProvince]
           ,[PostalCode]
           ,[CountryCode]
           ,[WorkStateProvince]
           ,[DateofBirth]
           ,[Gender]
           ,[MaritalStatus]
           ,[Occupation]
           ,[HireDate]
           ,[EmploymentTerminationDate]
           ,[EmploymentStatus]
           ,[WeeklyScheduledWorkHours]
           ,[DateofLastSalaryChange]
           ,[AccommodatesRestrictions]
           ,[SickPayHours]
           ,[EmployeeTaxpayerID]
           ,[OriginalHireDate]
           ,[Filler29])
SELECT [mapArchiveBeginDate]
      ,[mapArchiveEndDate]
--      ,[mapDataChangeDate]
      ,[mapJobID]
      ,[mapJobRunLogID]
      ,[mapDirectionFlag]
      ,[mapSystemID]
      ,[mapClientID]
      ,[mapRecordType]
      ,[mapActionCode]
      ,[mapErrorCode]
      ,[mapArchiveBeginLogID]
      ,[mapArchiveEndLogID]
      ,[mapArchiveDeleteLogID]
      ,[mapArchiveIsCurrent]
      ,[mapArchiveIsDeleted]
      ,[RecordType]
      ,[CustomerNumber]
      ,[EmployeeID]
      ,[EmployeeIDType]
      ,[EmployeeFirstName]
      ,[EmployeeMiddleName]
      ,[EmployeeLastName]
      ,[StreetAddress1]
      ,[StreetAddress2]
      ,[StreetAddress3]
      ,[City]
      ,[ResidenceStateProvince]
      ,[PostalCode]
      ,[CountryCode]
      ,[WorkStateProvince]
      ,[DateofBirth]
      ,[Gender]
      ,[MaritalStatus]
      ,[Occupation]
      ,[HireDate]
      ,[EmploymentTerminationDate]
      ,[EmploymentStatus]
      ,[WeeklyScheduledWorkHours]
      ,[DateofLastSalaryChange]
      ,[AccommodatesRestrictions]
      ,[SickPayHours]
      ,[EmployeeTaxpayerID]
      ,[OriginalHireDate]
      ,[Filler29]
	from #ArchiveDataIOTCSDemoHistory


drop table #RunLogIDs
drop table #ArchiveDataIOTCSDemoHistory
drop table #OriginalArchiveDataIOTCSDemoHistory




go

dba.stagetodbo