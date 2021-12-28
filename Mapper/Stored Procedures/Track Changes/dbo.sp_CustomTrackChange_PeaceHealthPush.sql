create PROCEDURE stage.sp_CustomTrackChange_PeaceHealthPush
	(  
		@intClientID  		as int,   
		@intJobID    		as int, 
		@intLogLoadID  		as int,  
		@intTestMode  		as int,  
		@intAuditMode  		as int,  
		@intTrackChanges	as int  
	)  

AS

/******************************************************************
Purpose :	This proc will map extracted data for Peace Health Push
Inputs  :   ClientID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Larry Huse			6/19/19 - TASK0348122

History	:	

Notes	:

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)
Declare @intArchiveLoadLogID int    
Declare @vcRegValue    varchar(255)                          


SET NOCOUNT ON

SET @varStoredProc = object_name(@@procid)

Exec sp_mapGetDBRegValue @intClientID,                           
 @intJobID,                           
 'RestoreArchiveFromLoadLogID',                          
 @vcRegValue OUTPUT                          
                                 
Set @intArchiveLoadLogID = IsNull(@vcRegValue,-1)                          
          


/*************************************************************************                
 Update Terms Already Reported                
*************************************************************************/                
SET @varLogMsg = 'Update Terms Already Reported'                
                
UPDATE dg              
SET mapErrorCode = 99              
FROM DataIOGeneric dg              
 INNER JOIN archiveDataIOGeneric dga              
  ON dg.mapJobID = dga.mapJobID              
  AND dg.mapDirectionFlag = dga.mapDirectionFlag              
  AND dg.KeyField1 = dga.KeyField1
  and dg.keyField2 = dga.KeyField2
  and dg.KeyField3 = dga.KeyField3
  and dg.mapActionCode = dga.mapActionCode
  and dg.mapRecordType = dga.mapRecordType
WHERE dg.mapJobID = @intJobID              
 AND dg.mapDirectionFlag = 0              
 AND dg.mapActionCode = 'T'              
 and dg.mapRecordType = 'all'
                
select @varLogMsg = @varLogMsg + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
      

create table #ArchiveAllRecords
(
	IdentityID int identity(1,1),
	mapJobRunLogID int,
	mapSystemID int,
	mapActionCode varchar(10),
	KeyField1 varchar(255),
	KeyField2 varchar(255),
	KeyField3 varchar(255),
	DirectManagerCGID int,
	ManagerName VARCHAR(255),
	ManagerLastName varchar(255),
	ManagerfirstName varchar(255),
	ManagerEmail VARCHAR(255),
	PolicyID VARCHAR(255),
	Division VARCHAR(255),
	ReportingGroup VARCHAR(255)
)


create table #AllRecords
(
	IdentityID int identity(1,1),
	mapJobRunLogID int,
	mapSystemID int,
	mapActionCode varchar(10),
	KeyField1 varchar(255),
	KeyField2 varchar(255),
	KeyField3 varchar(255),
	DirectManagerCGID int,
	ManagerName VARCHAR(255),
	ManagerLastName varchar(255),
	ManagerfirstName varchar(255),
	ManagerEmail VARCHAR(255),
	PolicyID VARCHAR(255),
	Division VARCHAR(255),
	ReportingGroup VARCHAR(255)
)

insert into #ArchiveAllRecords
select mapJobRunLogID,
mapSystemID,
mapActionCode,
KeyField1,
KeyField2,
KeyField3,
Field1,
Field2,
Field8,
Field9,
Field3,
Field5,
Field6,
Field7
from ArchiveDataIOGeneric
where mapJobID = @intJobID
and maprecordtype = 'all'
--and exists (select *
--			from dataiogeneric
--			where ArchiveDataIOGeneric.mapJobID = DataIOGeneric.mapjobid
--			and ArchiveDataIOGeneric.KeyField1 = DataIOGeneric.KeyField1
--			and ArchiveDataIOGeneric.KeyField2 = DataIOGeneric.KeyField2
--			and ArchiveDataIOGeneric.KeyField3 = DataIOGeneric.KeyField3
--			and ArchiveDataIOGeneric.mapActionCode = DataIOGeneric.mapActionCode
--			and archivedataiogeneric.mapRecordType = dataiogeneric.maprecordtype
--			and dataiogeneric.maperrorcode is null
--			)

insert into #AllRecords
select mapJobRunLogID,
mapSystemID,
mapActionCode,
KeyField1,
KeyField2,
KeyField3,
Field1,
Field2,
Field8,
Field9,
Field3,
Field5,
Field6,
Field7
from DataIOGeneric
where mapJobID = @intJobID
and maprecordtype = 'all'
and mapErrorCode is null


CREATE NONCLUSTERED INDEX ix_AllRecords on #AllRecords ([mapActionCode])
INCLUDE ([KeyField1],[KeyField2],[KeyField3])

CREATE NONCLUSTERED INDEX ix_AllRecords_1 ON #AllRecords ([mapActionCode],[DirectManagerCGID],[PolicyID],[ReportingGroup])
CREATE NONCLUSTERED INDEX ix_AllRecords2 on #AllRecords ([mapActionCode],[KeyField1],[KeyField2],[KeyField3])
CREATE NONCLUSTERED INDEX ix_AllRecords3 on #AllRecords ([KeyField1],[KeyField3])
INCLUDE ([KeyField2])

create index ix_ArchiveRecords on #ArchiveAllRecords (DirectManagerCGID, PolicyID, ReportingGroup)


SET @varLogMsg = 'Add new records'                

INSERT INTO  DataIOGeneric
(
 mapJobID,
 mapJobRunLogID,
 mapDirectionFlag,
 mapSystemID,
 mapClientID,
 mapRecordType,
 KeyField1,
 KeyField2,
 KeyField3,
Field1,
Field2,
Field3,
Field5,
Field6,
Field7,
Field8,
Field9,
Field10,
Field11,
Field12,
Field13,
Field14
)
select @intJobID,					-- mapJobID
 mapJobRunLogID,			-- mapJobRunLogID
 0,							-- mapDirectionFlag
 mapSystemID,				-- mapSystemID
 @intClientID,				-- mapClientID
 'D',						-- mapRecordType
 convert(varchar(255),'CGID' + convert(varchar(240),#AllRecords.DirectManagerCGID)),     -- KeyField1                  
 convert(varchar(255),'RG' + convert(varchar(250),#AllRecords.ReportingGroup)) , -- KeyField2       
 convert(varchar(255),'P' + convert(varchar(250),#AllRecords.PolicyID)) , -- KeyField3           
 #AllRecords.DirectManagerCGID,
 #AllRecords.ManagerName,
 #AllRecords.ManagerEmail,
 null,
 null,
 null,
 #AllRecords.DirectManagerCGID,
 #AllRecords.PolicyID,
 #AllRecords.Division,
 #AllRecords.ReportingGroup,
 null,
 #AllRecords.ManagerLastName,
 #AllRecords.ManagerfirstName
from #AllRecords 
where mapActionCode = 'N'
and not exists (select *
				from #ArchiveAllRecords
				where #AllRecords.KeyField1 = #ArchiveAllRecords.KeyField1
					and #AllRecords.KeyField2 != #ArchiveAllRecords.KeyField2
					and #AllRecords.KeyField3 = #ArchiveAllRecords.KeyField3
					and exists (select *
								from #AllRecords all2
								where all2.KeyField1 = #ArchiveAllRecords.KeyField1
									and all2.KeyField2 = #ArchiveAllRecords.KeyField2
									and all2.KeyField3 = #ArchiveAllRecords.KeyField3
									and all2.mapActionCode = 't'
								)
			)


select @varLogMsg = @varLogMsg + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

SET @varLogMsg = 'Add change records'                

INSERT INTO  DataIOGeneric
(
 mapJobID,
 mapJobRunLogID,
 mapDirectionFlag,
 mapSystemID,
 mapClientID,
 mapRecordType,
 KeyField1,
 KeyField2,
 KeyField3,
Field1,
Field2,
Field3,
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
Field15
)
select @intJobID,					-- mapJobID
 #AllRecords.mapJobRunLogID,			-- mapJobRunLogID
 0,							-- mapDirectionFlag
 #AllRecords.mapSystemID,				-- mapSystemID
 @intClientID,				-- mapClientID
 'D',						-- mapRecordType
 convert(varchar(255),'CGID' + convert(varchar(240),#AllRecords.DirectManagerCGID)),     -- KeyField1                  
 convert(varchar(255),'RG' + convert(varchar(250),#AllRecords.ReportingGroup)) , -- KeyField2       
 convert(varchar(255),'P' + convert(varchar(250),#AllRecords.PolicyID)) , -- KeyField3           
 #AllRecords.DirectManagerCGID,
 #AllRecords.ManagerName,
 #AllRecords.ManagerEmail,
 #ArchiveAllRecords.PolicyID,
 #ArchiveAllRecords.Division,
 #ArchiveAllRecords.ReportingGroup,
 #AllRecords.DirectManagerCGID,
 #AllRecords.PolicyID,
 #AllRecords.Division,
 #AllRecords.ReportingGroup,
 null,
 #AllRecords.ManagerLastName,
 #AllRecords.ManagerfirstName,
 #ArchiveAllRecords.ManagerEmail

from #AllRecords 
	inner join #ArchiveAllRecords
		on #AllRecords.KeyField1 = #ArchiveAllRecords.KeyField1
			and #AllRecords.KeyField2 = #ArchiveAllRecords.KeyField2
			and #AllRecords.KeyField3 = #ArchiveAllRecords.KeyField3
where #AllRecords.mapActionCode = 'c'




select @varLogMsg = @varLogMsg + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


----------------

--SET @varLogMsg = 'Add change records (2)'                


--INSERT INTO  DataIOGeneric
--(
-- mapJobID,
-- mapJobRunLogID,
-- mapDirectionFlag,
-- mapSystemID,
-- mapClientID,
-- mapRecordType,
-- KeyField1,
-- KeyField2,
-- KeyField3,
--Field1,
--Field2,
--Field3,
--Field5,
--Field6,
--Field7,
--Field8,
--Field9,
--Field10,
--Field11,
--Field12,
--Field13,
--Field14,
--Field15
--)
--select distinct @intJobID,					-- mapJobID
-- #AllRecords.mapJobRunLogID,			-- mapJobRunLogID
-- 0,							-- mapDirectionFlag
-- #AllRecords.mapSystemID,				-- mapSystemID
-- @intClientID,				-- mapClientID
-- 'D',						-- mapRecordType
-- convert(varchar(255),'CGID' + convert(varchar(240),#AllRecords.DirectManagerCGID)),     -- KeyField1                  
-- convert(varchar(255),'RG' + convert(varchar(250),#AllRecords.ReportingGroup)) , -- KeyField2       
-- convert(varchar(255),'P' + convert(varchar(250),#AllRecords.PolicyID)) , -- KeyField3           
-- #AllRecords.DirectManagerCGID,
-- #AllRecords.ManagerName,
-- #AllRecords.ManagerEmail,
-- #ArchiveAllRecords.PolicyID,
-- #ArchiveAllRecords.Division,
-- #ArchiveAllRecords.ReportingGroup,
-- #AllRecords.DirectManagerCGID,
-- #AllRecords.PolicyID,
-- #AllRecords.Division,
-- #AllRecords.ReportingGroup,
-- null,
-- #AllRecords.ManagerLastName,
-- #AllRecords.ManagerfirstName,
-- #ArchiveAllRecords.ManagerEmail

--from #AllRecords 
--	inner join #ArchiveAllRecords
--		on #AllRecords.KeyField1 = #ArchiveAllRecords.KeyField1
--			and #AllRecords.KeyField2 != #ArchiveAllRecords.KeyField2
--			and #AllRecords.KeyField3 = #ArchiveAllRecords.KeyField3
--	inner join #AllRecords all2
--		on all2.KeyField1 = #ArchiveAllRecords.KeyField1
--			and all2.KeyField2 = #ArchiveAllRecords.KeyField2
--			and all2.KeyField3 = #ArchiveAllRecords.KeyField3
--			and all2.mapActionCode = 't'
--where #AllRecords.mapActionCode = 'N'



;with cte(IdentityID,
			DirectManagerCGID, 
			ReportingGroup, 
			Division,
			PolicyID, 
			ManagerEmail,
			ManagerName
		) as
(
select IdentityID,
	DirectManagerCGID,
	ReportingGroup,
	Division,
	PolicyID,
	ManagerName,
	ManagerEmail
from #AllRecords
where Identityid = 1

union all

select #AllRecords.IdentityID,
	#AllRecords.DirectManagerCGID,
	#AllRecords.ReportingGroup,
	#AllRecords.Division,
	#AllRecords.PolicyID,
	#AllRecords.ManagerName,
	#AllRecords.ManagerEmail
from #AllRecords
	inner join cte
		on #AllRecords.IdentityID = cte.IdentityID + 1
),
cteArchive (IdentityID,
			DirectManagerCGID, 
			ReportingGroup, 
			Division,
			PolicyID, 
			ManagerEmail,
			ManagerName) as
(
select IdentityID,
	DirectManagerCGID,
	ReportingGroup,
	Division,
	PolicyID,
	ManagerName,
	ManagerEmail
from #ArchiveAllRecords
where Identityid = 1

union all

select #ArchiveAllRecords.IdentityID,
	#ArchiveAllRecords.DirectManagerCGID,
	#ArchiveAllRecords.ReportingGroup,
	#ArchiveAllRecords.Division,
	#ArchiveAllRecords.PolicyID,
	#ArchiveAllRecords.ManagerName,
	#ArchiveAllRecords.ManagerEmail
from #ArchiveAllRecords
	inner join cteArchive
		on #ArchiveAllRecords.IdentityID = cteArchive.IdentityID + 1
),
cteBothIdentities (DirectManagerCGID, PolicyID, AllRecordsIdentityID, ArchiveIdentityID, AllRecordsReportingGroup, ArchiveReportingGroup)
as
(
	select cte.DirectManagerCGID,
		cte.PolicyID,
		cte.IdentityID,
		cteArchive.IdentityID,
		cte.ReportingGroup,
		cteArchive.ReportingGroup
	from cte
		inner join cteArchive
			on cte.DirectManagerCGID = cteArchive.DirectManagerCGID
				and cte.PolicyID = cteArchive.PolicyID
				and cte.ReportingGroup != cteArchive.ReportingGroup
		
),
cteMultipleArchiveIdentities (AllRecordsIdentityID)
as
(
	select AllRecordsIdentityID
	from cteBothIdentities
	group by AllRecordsIdentityID
	having count(*) > 1
),
cteCombinedIdentitiesForMultiples (DirectManagerCGID, PolicyID, AllRecordsIdentityID, ArchiveIdentityID, AllRecordsReportingGroup, ArchiveReportingGroup)
as
(
	select cteBothIdentities.DirectManagerCGID,
		cteBothIdentities.PolicyID,
		cteBothIdentities.AllRecordsIdentityID, 
		cteBothIdentities.ArchiveIdentityID,
		cteBothIdentities.AllRecordsReportingGroup,
		cteBothIdentities.ArchiveReportingGroup
	from cteMultipleArchiveIdentities
		inner join cteBothIdentities
			on cteMultipleArchiveIdentities.AllRecordsIdentityID = cteBothIdentities.AllRecordsIdentityID
		
),
cteDistinctAllRecordsReportingGroups (DirectManagerCGID, AllRecordsReportingGroup)
as
(
select distinct DirectManagerCGID, 
	AllRecordsReportingGroup 
from cteCombinedIdentitiesForMultiples
),
cteDistinctArchiveRecordsReportingGroups (DirectManagerCGID, ArchiveReportingGroup)
as
(
select distinct DirectManagerCGID, 
	ArchiveReportingGroup 
from cteCombinedIdentitiesForMultiples
),
cteDistinctAllRecordsReportingGroupsWithSortID (DirectManagerCGID, AllRecordsReportingGroup, SortID)
as
(
select DirectManagerCGID, 
	AllRecordsReportingGroup ,
	ROW_NUMBER() over (partition by DirectManagerCGID order by DirectManagerCGID) 
from cteDistinctAllRecordsReportingGroups
),
cteDistinctArchiveRecordsReportingGroupsWithSortID (DirectManagerCGID, ArchiveReportingGroup, SortID)
as
(
select distinct DirectManagerCGID, 
	ArchiveReportingGroup ,
	ROW_NUMBER() over (partition by DirectManagerCGID order by DirectManagerCGID) 
from cteDistinctArchiveRecordsReportingGroups
),
cteMatching (DirectManagerCGID, AllRecordsReportingGroup, ArchiveReportingGroup)
as
(
	select cteDistinctAllRecordsReportingGroupsWithSortID.DirectManagerCGID,
		cteDistinctAllRecordsReportingGroupsWithSortID.AllRecordsReportingGroup,
		cteDistinctArchiveRecordsReportingGroupsWithSortID.ArchiveReportingGroup
	from cteDistinctAllRecordsReportingGroupsWithSortID
		inner join cteDistinctArchiveRecordsReportingGroupsWithSortID
			on cteDistinctAllRecordsReportingGroupsWithSortID.DirectManagerCGID = cteDistinctArchiveRecordsReportingGroupsWithSortID.DirectManagerCGID
				and cteDistinctAllRecordsReportingGroupsWithSortID.SortID = cteDistinctArchiveRecordsReportingGroupsWithSortID.SortID
),
cteAllRecordMinimumIDS (DirectManagerCGID, AllRecordsReportingGroup, AllRecordsIdentityID)
as
(
	select DirectManagerCGID, AllRecordsReportingGroup, min(AllRecordsIdentityID)
	from cteCombinedIdentitiesForMultiples
	group by DirectManagerCGID, AllRecordsReportingGroup

),
cteArchiveMinimumIDS (DirectManagerCGID, ArchiveReportingGroup, ArchiveIdentityID)
as
(
	select DirectManagerCGID, ArchiveReportingGroup, min(ArchiveIdentityID)
	from cteCombinedIdentitiesForMultiples
	group by DirectManagerCGID, ArchiveReportingGroup
),
ctePolicyIDs (DirectManagerCGID, PolicyID)
as
(
	select distinct DirectManagerCGID,
		PolicyID
	from cteCombinedIdentitiesForMultiples
)
,
cteFinal (DirectManagerCGID, NewReportingGroup, PreviousReportingGroup, PolicyID, AllRecordsIdentityID, ArchiveIdentityID)
as
(
select cteMatching.DirectManagerCGID, 
		cteMatching.AllRecordsReportingGroup, 
		cteMatching.ArchiveReportingGroup, 
		ctePolicyIDs.PolicyID,
		cteCombinedIdentitiesForMultiplesWithPolicyIDs.AllRecordsIdentityID,
		cteCombinedIdentitiesForMultiplesWithPolicyIDs.ArchiveIdentityID
from cteMatching
	inner join cteAllRecordMinimumIDS
		on cteMatching.DirectManagerCGID = cteAllRecordMinimumIDS.DirectManagerCGID
			and cteMatching.AllRecordsReportingGroup = cteAllRecordMinimumIDS.AllRecordsReportingGroup
	inner join cteArchiveMinimumIDS
		on cteMatching.DirectManagerCGID = cteArchiveMinimumIDS.DirectManagerCGID
			and cteMatching.ArchiveReportingGroup = cteArchiveMinimumIDS.ArchiveReportingGroup
	inner join cteCombinedIdentitiesForMultiples 
		on cteAllRecordMinimumIDS.DirectManagerCGID = cteCombinedIdentitiesForMultiples.DirectManagerCGID
			and cteAllRecordMinimumIDS.AllRecordsReportingGroup = cteCombinedIdentitiesForMultiples.AllRecordsReportingGroup
			and cteAllRecordMinimumIDS.AllRecordsIdentityID = cteCombinedIdentitiesForMultiples.AllRecordsIdentityID
			and cteArchiveMinimumIDS.DirectManagerCGID = cteCombinedIdentitiesForMultiples.DirectManagerCGID
			and cteArchiveMinimumIDS.ArchiveReportingGroup = cteCombinedIdentitiesForMultiples.ArchiveReportingGroup
			and cteArchiveMinimumIDS.ArchiveIdentityID = cteCombinedIdentitiesForMultiples.ArchiveIdentityID
	inner join ctePolicyIDs
		on cteMatching.DirectManagerCGID = ctePolicyIDs.DirectManagerCGID
	inner join cteCombinedIdentitiesForMultiples cteCombinedIdentitiesForMultiplesWithPolicyIDs
		on cteCombinedIdentitiesForMultiples.DirectManagerCGID = cteCombinedIdentitiesForMultiplesWithPolicyIDs.DirectManagerCGID
			and cteCombinedIdentitiesForMultiples.AllRecordsReportingGroup = cteCombinedIdentitiesForMultiplesWithPolicyIDs.AllRecordsReportingGroup
			and cteCombinedIdentitiesForMultiples.ArchiveReportingGroup = cteCombinedIdentitiesForMultiplesWithPolicyIDs.ArchiveReportingGroup
			and ctePolicyIDs.PolicyID = cteCombinedIdentitiesForMultiplesWithPolicyIDs.PolicyID

)

select *
into #Final
from cteFinal
option (maxrecursion 0)



SET @varLogMsg = 'Add change records (2)'                


INSERT INTO  DataIOGeneric
(
 mapJobID,
 mapJobRunLogID,
 mapDirectionFlag,
 mapSystemID,
 mapClientID,
 mapRecordType,
 KeyField1,
 KeyField2,
 KeyField3,
Field1,
Field2,
Field3,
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
Field15
)

select distinct @intJobID,					-- mapJobID
 #AllRecords.mapJobRunLogID,			-- mapJobRunLogID
 0,							-- mapDirectionFlag
 #AllRecords.mapSystemID,				-- mapSystemID
 @intClientID,				-- mapClientID
 'D',						-- mapRecordType
 convert(varchar(255),'CGID' + convert(varchar(240),#AllRecords.DirectManagerCGID)),     -- KeyField1                  
 convert(varchar(255),'RG' + convert(varchar(250),#AllRecords.ReportingGroup)) , -- KeyField2       
 convert(varchar(255),'P' + convert(varchar(250),#AllRecords.PolicyID)) , -- KeyField3           
 #AllRecords.DirectManagerCGID,
 #AllRecords.ManagerName,
 #AllRecords.ManagerEmail,
 #ArchiveAllRecords.PolicyID,
 #ArchiveAllRecords.Division,
 #ArchiveAllRecords.ReportingGroup,
 #AllRecords.DirectManagerCGID,
 #AllRecords.PolicyID,
 #AllRecords.Division,
 #AllRecords.ReportingGroup,
 null,
 #AllRecords.ManagerLastName,
 #AllRecords.ManagerfirstName,
 #ArchiveAllRecords.ManagerEmail

from #AllRecords 
	inner join #ArchiveAllRecords
		on #AllRecords.KeyField1 = #ArchiveAllRecords.KeyField1
			and #AllRecords.KeyField2 != #ArchiveAllRecords.KeyField2
			and #AllRecords.KeyField3 = #ArchiveAllRecords.KeyField3
	inner join #AllRecords all2
		on all2.KeyField1 = #ArchiveAllRecords.KeyField1
			and all2.KeyField2 = #ArchiveAllRecords.KeyField2
			and all2.KeyField3 = #ArchiveAllRecords.KeyField3
			and all2.mapActionCode = 't'
where #AllRecords.mapActionCode = 'N'
and not exists (select *
				from #Final
				where #AllRecords.DirectManagerCGID = #Final.DirectManagerCGID
					and #AllRecords.ReportingGroup = #Final.NewReportingGroup)
and not exists (select *
				from #Final
				where #AllRecords.DirectManagerCGID = #Final.DirectManagerCGID
					and #ArchiveAllRecords.ReportingGroup = #Final.PreviousReportingGroup)


select @varLogMsg = @varLogMsg + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


SET @varLogMsg = 'Add change records (3)'                


INSERT INTO  DataIOGeneric
(
 mapJobID,
 mapJobRunLogID,
 mapDirectionFlag,
 mapSystemID,
 mapClientID,
 mapRecordType,
 KeyField1,
 KeyField2,
 KeyField3,
Field1,
Field2,
Field3,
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
Field15
)

select distinct @intJobID,					-- mapJobID
 #AllRecords.mapJobRunLogID,			-- mapJobRunLogID
 0,							-- mapDirectionFlag
 #AllRecords.mapSystemID,				-- mapSystemID
 @intClientID,				-- mapClientID
 'D',						-- mapRecordType
 convert(varchar(255),'CGID' + convert(varchar(240),#AllRecords.DirectManagerCGID)),     -- KeyField1                  
 convert(varchar(255),'RG' + convert(varchar(250),#AllRecords.ReportingGroup)) , -- KeyField2       
 convert(varchar(255),'P' + convert(varchar(250),#AllRecords.PolicyID)) , -- KeyField3           
 #AllRecords.DirectManagerCGID,
 #AllRecords.ManagerName,
 #AllRecords.ManagerEmail,
 #ArchiveAllRecords.PolicyID,
 #ArchiveAllRecords.Division,
 #ArchiveAllRecords.ReportingGroup,
 #AllRecords.DirectManagerCGID,
 #AllRecords.PolicyID,
 #AllRecords.Division,
 #AllRecords.ReportingGroup,
 null,
 #AllRecords.ManagerLastName,
 #AllRecords.ManagerfirstName,
 #ArchiveAllRecords.ManagerEmail

from #AllRecords 
	inner join #ArchiveAllRecords
		on #AllRecords.KeyField1 = #ArchiveAllRecords.KeyField1
			and #AllRecords.KeyField2 != #ArchiveAllRecords.KeyField2
			and #AllRecords.KeyField3 = #ArchiveAllRecords.KeyField3
	inner join #AllRecords all2
		on all2.KeyField1 = #ArchiveAllRecords.KeyField1
			and all2.KeyField2 = #ArchiveAllRecords.KeyField2
			and all2.KeyField3 = #ArchiveAllRecords.KeyField3
			and all2.mapActionCode = 't'
	inner join #Final
		on #AllRecords.DirectManagerCGID = #Final.DirectManagerCGID
			and #AllRecords.IdentityID = #Final.AllRecordsIdentityID
			and #ArchiveAllRecords.IdentityID = #Final.ArchiveIdentityID
where #AllRecords.mapActionCode = 'N'

select @varLogMsg = @varLogMsg + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg



-----------------


SET @varLogMsg = 'Add term records'                


INSERT INTO  DataIOGeneric
(
 mapJobID,
 mapJobRunLogID,
 mapDirectionFlag,
 mapSystemID,
 mapClientID,
 mapRecordType,
 KeyField1,
 KeyField2,
 KeyField3,
Field1,
Field2,
Field3,
Field5,
Field6,
Field7,
Field8,
Field9,
Field10,
Field11,
Field15,
Field16
)
select distinct @intJobID,					-- mapJobID
 #AllRecords.mapJobRunLogID,			-- mapJobRunLogID
 0,							-- mapDirectionFlag
 #AllRecords.mapSystemID,				-- mapSystemID
 @intClientID,				-- mapClientID
 'D',						-- mapRecordType
 convert(varchar(255),'CGID' + convert(varchar(240),#AllRecords.DirectManagerCGID)),     -- KeyField1                  
 convert(varchar(255),'RG' + convert(varchar(250),#AllRecords.ReportingGroup)) , -- KeyField2       
 convert(varchar(255),'P' + convert(varchar(250),#AllRecords.PolicyID)) , -- KeyField3           
 null,
 null,
 null,
 #AllRecords.PolicyID,
 #AllRecords.Division,
 #AllRecords.ReportingGroup,
 null,
 null,
 null,
 null,
 #AllRecords.ManagerEmail,
 'Y'



from #AllRecords 
	inner join #AllRecords otherRecord
		on #AllRecords.KeyField1 = otherRecord.KeyField1
			and #AllRecords.KeyField2 != otherRecord.KeyField2
			and #AllRecords.KeyField3 = otherRecord.KeyField3
			and otherRecord.mapActionCode is null
where #AllRecords.mapActionCode = 't'
and not exists (select *
				from #AllRecords newRecord
				where #AllRecords.KeyField1 = newRecord.KeyField1
					and #AllRecords.KeyField2 != newRecord.KeyField2
					and #AllRecords.KeyField3 = newRecord.KeyField3
					and newRecord.mapActionCode = 'N')


select @varLogMsg = @varLogMsg + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


SET @varLogMsg = 'Add term records (2)'                


INSERT INTO  DataIOGeneric
(
 mapJobID,
 mapJobRunLogID,
 mapDirectionFlag,
 mapSystemID,
 mapClientID,
 mapRecordType,
 KeyField1,
 KeyField2,
 KeyField3,
Field1,
Field2,
Field3,
Field5,
Field6,
Field7,
Field8,
Field9,
Field10,
Field11,
Field12,
Field15
)
select @intJobID,					-- mapJobID
 #AllRecords.mapJobRunLogID,			-- mapJobRunLogID
 0,							-- mapDirectionFlag
 #AllRecords.mapSystemID,				-- mapSystemID
 @intClientID,				-- mapClientID
 'D',						-- mapRecordType
 convert(varchar(255),'CGID' + convert(varchar(240),#AllRecords.DirectManagerCGID)),     -- KeyField1                  
 convert(varchar(255),'RG' + convert(varchar(250),#AllRecords.ReportingGroup)) , -- KeyField2       
 convert(varchar(255),'P' + convert(varchar(250),#AllRecords.PolicyID)) , -- KeyField3           
 null,
 null,
 null,
 #AllRecords.PolicyID,
 #AllRecords.Division,
 #AllRecords.ReportingGroup,
 null,
 null,
 null,
 null,
 'Y',
 #AllRecords.ManagerEmail


from #AllRecords 
where #AllRecords.mapActionCode = 't'
and not exists (select *
				from #AllRecords otherRecord
				where #AllRecords.KeyField1 = otherRecord.KeyField1
				and #AllRecords.KeyField2 != otherRecord.KeyField2
				and #AllRecords.KeyField3 = otherRecord.KeyField3)

select @varLogMsg = @varLogMsg + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


drop table #AllRecords
drop table #ArchiveAllRecords
drop table #Final

RETURN



ERRORHANDLER:
	--Get the SP Name
	SELECT	@varSPName = object_name(@@PROCID)

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN


go
dba.stagetodbo
go
