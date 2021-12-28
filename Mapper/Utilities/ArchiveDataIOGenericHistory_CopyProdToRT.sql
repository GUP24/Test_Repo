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


CREATE TABLE #ArchiveDataIOGenericHistory(
	[mapRecordID] [bigint] IDENTITY(1,1) NOT NULL,
	[mapArchiveBeginDate] [smalldatetime] NULL,
	[mapArchiveEndDate] [smalldatetime] NULL,
--	[mapDataChangeDate] [dbo].[RecordChangeDate] NOT NULL,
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
	[KeyField1] [varchar](255) NOT NULL,
	[KeyField2] [varchar](255) NOT NULL,
	[KeyField3] [varchar](255) NOT NULL,
	[Field1] [varchar](255) NULL,
	[Field2] [varchar](255) NULL,
	[Field3] [varchar](255) NULL,
	[Field4] [varchar](255) NULL,
	[Field5] [varchar](255) NULL,
	[Field6] [varchar](255) NULL,
	[Field7] [varchar](255) NULL,
	[Field8] [varchar](255) NULL,
	[Field9] [varchar](255) NULL,
	[Field10] [varchar](255) NULL,
	[Field11] [varchar](255) NULL,
	[Field12] [varchar](255) NULL,
	[Field13] [varchar](255) NULL,
	[Field14] [varchar](255) NULL,
	[Field15] [varchar](255) NULL,
	[Field16] [varchar](255) NULL,
	[Field17] [varchar](255) NULL,
	[Field18] [varchar](255) NULL,
	[Field19] [varchar](255) NULL,
	[Field20] [varchar](255) NULL,
	[Field21] [varchar](255) NULL,
	[Field22] [varchar](255) NULL,
	[Field23] [varchar](255) NULL,
	[Field24] [varchar](255) NULL,
	[Field25] [varchar](255) NULL,
	[Field26] [varchar](255) NULL,
	[Field27] [varchar](255) NULL,
	[Field28] [varchar](255) NULL,
	[Field29] [varchar](255) NULL,
	[Field30] [varchar](255) NULL,
	[Field31] [varchar](255) NULL,
	[Field32] [varchar](255) NULL,
	[Field33] [varchar](255) NULL,
	[Field34] [varchar](255) NULL,
	[Field35] [varchar](255) NULL,
	[Field36] [varchar](255) NULL,
	[Field37] [varchar](255) NULL,
	[Field38] [varchar](255) NULL,
	[Field39] [varchar](255) NULL,
	[Field40] [varchar](255) NULL,
	[Field41] [varchar](255) NULL,
	[Field42] [varchar](255) NULL,
	[Field43] [varchar](255) NULL,
	[Field44] [varchar](255) NULL,
	[Field45] [varchar](255) NULL,
	[Field46] [varchar](255) NULL,
	[Field47] [varchar](255) NULL,
	[Field48] [varchar](255) NULL,
	[Field49] [varchar](255) NULL,
	[Field50] [varchar](255) NULL,
	[Field51] [varchar](255) NULL,
	[Field52] [varchar](255) NULL,
	[Field53] [varchar](255) NULL,
	[Field54] [varchar](255) NULL,
	[Field55] [varchar](255) NULL,
	[Field56] [varchar](255) NULL,
	[Field57] [varchar](255) NULL,
	[Field58] [varchar](255) NULL,
	[Field59] [varchar](255) NULL,
	[Field60] [varchar](255) NULL,
	[Field61] [varchar](255) NULL,
	[Field62] [varchar](255) NULL,
	[Field63] [varchar](255) NULL,
	[Field64] [varchar](255) NULL,
	[Field65] [varchar](255) NULL,
	[Field66] [varchar](255) NULL,
	[Field67] [varchar](255) NULL,
	[Field68] [varchar](255) NULL,
	[Field69] [varchar](255) NULL,
	[Field70] [varchar](255) NULL
)

CREATE TABLE #OriginalArchiveDataIOGenericHistory(
	[mapRecordID] [bigint] IDENTITY(1,1) NOT NULL,
	[mapArchiveBeginDate] [smalldatetime] NULL,
	[mapArchiveEndDate] [smalldatetime] NULL,
--	[mapDataChangeDate] [dbo].[RecordChangeDate] NOT NULL,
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
	[KeyField1] [varchar](255) NOT NULL,
	[KeyField2] [varchar](255) NOT NULL,
	[KeyField3] [varchar](255) NOT NULL,
	[Field1] [varchar](255) NULL,
	[Field2] [varchar](255) NULL,
	[Field3] [varchar](255) NULL,
	[Field4] [varchar](255) NULL,
	[Field5] [varchar](255) NULL,
	[Field6] [varchar](255) NULL,
	[Field7] [varchar](255) NULL,
	[Field8] [varchar](255) NULL,
	[Field9] [varchar](255) NULL,
	[Field10] [varchar](255) NULL,
	[Field11] [varchar](255) NULL,
	[Field12] [varchar](255) NULL,
	[Field13] [varchar](255) NULL,
	[Field14] [varchar](255) NULL,
	[Field15] [varchar](255) NULL,
	[Field16] [varchar](255) NULL,
	[Field17] [varchar](255) NULL,
	[Field18] [varchar](255) NULL,
	[Field19] [varchar](255) NULL,
	[Field20] [varchar](255) NULL,
	[Field21] [varchar](255) NULL,
	[Field22] [varchar](255) NULL,
	[Field23] [varchar](255) NULL,
	[Field24] [varchar](255) NULL,
	[Field25] [varchar](255) NULL,
	[Field26] [varchar](255) NULL,
	[Field27] [varchar](255) NULL,
	[Field28] [varchar](255) NULL,
	[Field29] [varchar](255) NULL,
	[Field30] [varchar](255) NULL,
	[Field31] [varchar](255) NULL,
	[Field32] [varchar](255) NULL,
	[Field33] [varchar](255) NULL,
	[Field34] [varchar](255) NULL,
	[Field35] [varchar](255) NULL,
	[Field36] [varchar](255) NULL,
	[Field37] [varchar](255) NULL,
	[Field38] [varchar](255) NULL,
	[Field39] [varchar](255) NULL,
	[Field40] [varchar](255) NULL,
	[Field41] [varchar](255) NULL,
	[Field42] [varchar](255) NULL,
	[Field43] [varchar](255) NULL,
	[Field44] [varchar](255) NULL,
	[Field45] [varchar](255) NULL,
	[Field46] [varchar](255) NULL,
	[Field47] [varchar](255) NULL,
	[Field48] [varchar](255) NULL,
	[Field49] [varchar](255) NULL,
	[Field50] [varchar](255) NULL,
	[Field51] [varchar](255) NULL,
	[Field52] [varchar](255) NULL,
	[Field53] [varchar](255) NULL,
	[Field54] [varchar](255) NULL,
	[Field55] [varchar](255) NULL,
	[Field56] [varchar](255) NULL,
	[Field57] [varchar](255) NULL,
	[Field58] [varchar](255) NULL,
	[Field59] [varchar](255) NULL,
	[Field60] [varchar](255) NULL,
	[Field61] [varchar](255) NULL,
	[Field62] [varchar](255) NULL,
	[Field63] [varchar](255) NULL,
	[Field64] [varchar](255) NULL,
	[Field65] [varchar](255) NULL,
	[Field66] [varchar](255) NULL,
	[Field67] [varchar](255) NULL,
	[Field68] [varchar](255) NULL,
	[Field69] [varchar](255) NULL,
	[Field70] [varchar](255) NULL
)

delete
from mapper_rt.[dbo].ArchiveDataIOGenericHistory
where mapjobid = @mapJobID

INSERT INTO #OriginalArchiveDataIOGenericHistory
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
           ,[KeyField1]
           ,[KeyField2]
           ,[KeyField3]
           ,[Field1]
           ,[Field2]
           ,[Field3]
           ,[Field4]
           ,[Field5]
           ,[Field6]
           ,[Field7]
           ,[Field8]
           ,[Field9]
           ,[Field10]
           ,[Field11]
           ,[Field12]
           ,[Field13]
           ,[Field14]
           ,[Field15]
           ,[Field16]
           ,[Field17]
           ,[Field18]
           ,[Field19]
           ,[Field20]
           ,[Field21]
           ,[Field22]
           ,[Field23]
           ,[Field24]
           ,[Field25]
           ,[Field26]
           ,[Field27]
           ,[Field28]
           ,[Field29]
           ,[Field30]
           ,[Field31]
           ,[Field32]
           ,[Field33]
           ,[Field34]
           ,[Field35]
           ,[Field36]
           ,[Field37]
           ,[Field38]
           ,[Field39]
           ,[Field40]
           ,[Field41]
           ,[Field42]
           ,[Field43]
           ,[Field44]
           ,[Field45]
           ,[Field46]
           ,[Field47]
           ,[Field48]
           ,[Field49]
           ,[Field50]
           ,[Field51]
           ,[Field52]
           ,[Field53]
           ,[Field54]
           ,[Field55]
           ,[Field56]
           ,[Field57]
           ,[Field58]
           ,[Field59]
           ,[Field60]
           ,[Field61]
           ,[Field62]
           ,[Field63]
           ,[Field64]
           ,[Field65]
           ,[Field66]
           ,[Field67]
           ,[Field68]
           ,[Field69]
           ,[Field70])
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
      ,[KeyField1]
      ,[KeyField2]
      ,[KeyField3]
      ,[Field1]
      ,[Field2]
      ,[Field3]
      ,[Field4]
      ,[Field5]
      ,[Field6]
      ,[Field7]
      ,[Field8]
      ,[Field9]
      ,[Field10]
      ,[Field11]
      ,[Field12]
      ,[Field13]
      ,[Field14]
      ,[Field15]
      ,[Field16]
      ,[Field17]
      ,[Field18]
      ,[Field19]
      ,[Field20]
      ,[Field21]
      ,[Field22]
      ,[Field23]
      ,[Field24]
      ,[Field25]
      ,[Field26]
      ,[Field27]
      ,[Field28]
      ,[Field29]
      ,[Field30]
      ,[Field31]
      ,[Field32]
      ,[Field33]
      ,[Field34]
      ,[Field35]
      ,[Field36]
      ,[Field37]
      ,[Field38]
      ,[Field39]
      ,[Field40]
      ,[Field41]
      ,[Field42]
      ,[Field43]
      ,[Field44]
      ,[Field45]
      ,[Field46]
      ,[Field47]
      ,[Field48]
      ,[Field49]
      ,[Field50]
      ,[Field51]
      ,[Field52]
      ,[Field53]
      ,[Field54]
      ,[Field55]
      ,[Field56]
      ,[Field57]
      ,[Field58]
      ,[Field59]
      ,[Field60]
      ,[Field61]
      ,[Field62]
      ,[Field63]
      ,[Field64]
      ,[Field65]
      ,[Field66]
      ,[Field67]
      ,[Field68]
      ,[Field69]
      ,[Field70]
  FROM mapperp.[dbo].[ArchiveDataIOGenericHistory]
	where mapjobid = @mapJobID


insert into #RunLogIDs
select distinct mapFileLoadLogID
from mapperp.dbo.[mapJobsLog]
where mapjobsid = @mapJobID
and mapFileLoadLogID is not null
order by mapFileLoadLogID

create index ix_RunLogIDs_mapJobRunLogID on #RunLogIDs (mapJobRunLogID)


select distinct mapJobRunLogID
from #OriginalArchiveDataIOGenericHistory
order by mapJobRunLogID


select @indexID = 1
select @maxIndexID = max(IdentityID)
from #RunLogIDs


while @IndexID <= @maxIndexID
begin

	select @currentmapJobRunLogID = mapJobRunLogID
	from #RunLogIDs
	where IdentityID = @IndexID



	INSERT INTO #ArchiveDataIOGenericHistory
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
           ,[KeyField1]
           ,[KeyField2]
           ,[KeyField3]
           ,[Field1]
           ,[Field2]
           ,[Field3]
           ,[Field4]
           ,[Field5]
           ,[Field6]
           ,[Field7]
           ,[Field8]
           ,[Field9]
           ,[Field10]
           ,[Field11]
           ,[Field12]
           ,[Field13]
           ,[Field14]
           ,[Field15]
           ,[Field16]
           ,[Field17]
           ,[Field18]
           ,[Field19]
           ,[Field20]
           ,[Field21]
           ,[Field22]
           ,[Field23]
           ,[Field24]
           ,[Field25]
           ,[Field26]
           ,[Field27]
           ,[Field28]
           ,[Field29]
           ,[Field30]
           ,[Field31]
           ,[Field32]
           ,[Field33]
           ,[Field34]
           ,[Field35]
           ,[Field36]
           ,[Field37]
           ,[Field38]
           ,[Field39]
           ,[Field40]
           ,[Field41]
           ,[Field42]
           ,[Field43]
           ,[Field44]
           ,[Field45]
           ,[Field46]
           ,[Field47]
           ,[Field48]
           ,[Field49]
           ,[Field50]
           ,[Field51]
           ,[Field52]
           ,[Field53]
           ,[Field54]
           ,[Field55]
           ,[Field56]
           ,[Field57]
           ,[Field58]
           ,[Field59]
           ,[Field60]
           ,[Field61]
           ,[Field62]
           ,[Field63]
           ,[Field64]
           ,[Field65]
           ,[Field66]
           ,[Field67]
           ,[Field68]
           ,[Field69]
           ,[Field70])

SELECT [mapArchiveBeginDate]
      ,[mapArchiveEndDate]
--      ,[mapDataChangeDate]
      ,[mapJobID]
      ,h.[mapJobRunLogID]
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
      ,[KeyField1]
      ,[KeyField2]
      ,[KeyField3]
      ,[Field1]
      ,[Field2]
      ,[Field3]
      ,[Field4]
      ,[Field5]
      ,[Field6]
      ,[Field7]
      ,[Field8]
      ,[Field9]
      ,[Field10]
      ,[Field11]
      ,[Field12]
      ,[Field13]
      ,[Field14]
      ,[Field15]
      ,[Field16]
      ,[Field17]
      ,[Field18]
      ,[Field19]
      ,[Field20]
      ,[Field21]
      ,[Field22]
      ,[Field23]
      ,[Field24]
      ,[Field25]
      ,[Field26]
      ,[Field27]
      ,[Field28]
      ,[Field29]
      ,[Field30]
      ,[Field31]
      ,[Field32]
      ,[Field33]
      ,[Field34]
      ,[Field35]
      ,[Field36]
      ,[Field37]
      ,[Field38]
      ,[Field39]
      ,[Field40]
      ,[Field41]
      ,[Field42]
      ,[Field43]
      ,[Field44]
      ,[Field45]
      ,[Field46]
      ,[Field47]
      ,[Field48]
      ,[Field49]
      ,[Field50]
      ,[Field51]
      ,[Field52]
      ,[Field53]
      ,[Field54]
      ,[Field55]
      ,[Field56]
      ,[Field57]
      ,[Field58]
      ,[Field59]
      ,[Field60]
      ,[Field61]
      ,[Field62]
      ,[Field63]
      ,[Field64]
      ,[Field65]
      ,[Field66]
      ,[Field67]
      ,[Field68]
      ,[Field69]
      ,[Field70]
		  FROM #OriginalArchiveDataIOGenericHistory h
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




	INSERT INTO mapper_rt.[dbo].[ArchiveDataIOGenericHistory]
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
           ,[KeyField1]
           ,[KeyField2]
           ,[KeyField3]
           ,[Field1]
           ,[Field2]
           ,[Field3]
           ,[Field4]
           ,[Field5]
           ,[Field6]
           ,[Field7]
           ,[Field8]
           ,[Field9]
           ,[Field10]
           ,[Field11]
           ,[Field12]
           ,[Field13]
           ,[Field14]
           ,[Field15]
           ,[Field16]
           ,[Field17]
           ,[Field18]
           ,[Field19]
           ,[Field20]
           ,[Field21]
           ,[Field22]
           ,[Field23]
           ,[Field24]
           ,[Field25]
           ,[Field26]
           ,[Field27]
           ,[Field28]
           ,[Field29]
           ,[Field30]
           ,[Field31]
           ,[Field32]
           ,[Field33]
           ,[Field34]
           ,[Field35]
           ,[Field36]
           ,[Field37]
           ,[Field38]
           ,[Field39]
           ,[Field40]
           ,[Field41]
           ,[Field42]
           ,[Field43]
           ,[Field44]
           ,[Field45]
           ,[Field46]
           ,[Field47]
           ,[Field48]
           ,[Field49]
           ,[Field50]
           ,[Field51]
           ,[Field52]
           ,[Field53]
           ,[Field54]
           ,[Field55]
           ,[Field56]
           ,[Field57]
           ,[Field58]
           ,[Field59]
           ,[Field60]
           ,[Field61]
           ,[Field62]
           ,[Field63]
           ,[Field64]
           ,[Field65]
           ,[Field66]
           ,[Field67]
           ,[Field68]
           ,[Field69]
           ,[Field70])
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
      ,[KeyField1]
      ,[KeyField2]
      ,[KeyField3]
      ,[Field1]
      ,[Field2]
      ,[Field3]
      ,[Field4]
      ,[Field5]
      ,[Field6]
      ,[Field7]
      ,[Field8]
      ,[Field9]
      ,[Field10]
      ,[Field11]
      ,[Field12]
      ,[Field13]
      ,[Field14]
      ,[Field15]
      ,[Field16]
      ,[Field17]
      ,[Field18]
      ,[Field19]
      ,[Field20]
      ,[Field21]
      ,[Field22]
      ,[Field23]
      ,[Field24]
      ,[Field25]
      ,[Field26]
      ,[Field27]
      ,[Field28]
      ,[Field29]
      ,[Field30]
      ,[Field31]
      ,[Field32]
      ,[Field33]
      ,[Field34]
      ,[Field35]
      ,[Field36]
      ,[Field37]
      ,[Field38]
      ,[Field39]
      ,[Field40]
      ,[Field41]
      ,[Field42]
      ,[Field43]
      ,[Field44]
      ,[Field45]
      ,[Field46]
      ,[Field47]
      ,[Field48]
      ,[Field49]
      ,[Field50]
      ,[Field51]
      ,[Field52]
      ,[Field53]
      ,[Field54]
      ,[Field55]
      ,[Field56]
      ,[Field57]
      ,[Field58]
      ,[Field59]
      ,[Field60]
      ,[Field61]
      ,[Field62]
      ,[Field63]
      ,[Field64]
      ,[Field65]
      ,[Field66]
      ,[Field67]
      ,[Field68]
      ,[Field69]
      ,[Field70]
	from #ArchiveDataIOGenericHistory


drop table #RunLogIDs
drop table #ArchiveDataIOGenericHistory
drop table #OriginalArchiveDataIOGenericHistory




go

dba.stagetodbo