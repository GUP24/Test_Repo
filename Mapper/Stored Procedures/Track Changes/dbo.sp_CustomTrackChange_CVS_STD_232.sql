create PROCEDURE stage.sp_CustomTrackChange_CVS_STD_232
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
Purpose :	This proc will map extracted data for CVS STD
Inputs  :   ClientID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Larry Huse			3/5/2021 - TASK0518123

History	:	

Notes	:

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)


SET NOCOUNT ON

SET @varStoredProc = object_name(@@procid)

create table #ArchiveAllClaims
(
	mapJobRunLogID int,
	mapSystemID int,
	mapActionCode varchar(10),
	ClaimID	 int,
	EmployeeID varchar(50),
	EmployerReferenceCode varchar(10),
	LastDateWorked datetime,
	DateOfDisability datetime,
	BenefitBeginDate datetime,
	ApprovedThroughDate datetime,
	LeaveReasonCode varchar(255),
	ClaimStatus varchar(255),
	StatusReason varchar(255),
	StatusReasonDate datetime,
	DeliveryDate datetime,
	RecordType varchar(20)
)


create table #AllClaims
(
	mapJobRunLogID int,
	mapSystemID int,
	mapActionCode varchar(10),
	ClaimID	 int,
	EmployeeID varchar(50),
	EmployerReferenceCode varchar(10),
	LastDateWorked datetime,
	DateOfDisability datetime,
	BenefitBeginDate datetime,
	ApprovedThroughDate datetime,
	LeaveReasonCode varchar(255),
	ClaimStatus varchar(255),
	StatusReason varchar(255),
	StatusReasonDate datetime,
	DeliveryDate datetime,
	RecordType varchar(20)
)

insert into #ArchiveAllClaims
select mapJobRunLogID,
mapSystemID,
mapActionCode,
Field12,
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
Field13
from ArchiveDataIOGeneric_232
where mapJobID = @intJobID
and maprecordtype = 'a'


insert into #AllClaims
select mapJobRunLogID,
mapSystemID,
mapActionCode,
Field12,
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
Field13
from DataIOGeneric_232
where mapJobID = @intJobID
and maprecordtype = 'a'

delete
from #AllClaims
where ClaimStatus = 'Closed'
and exists (select *
			from #ArchiveAllClaims
			where #AllClaims.ClaimID = #ArchiveAllClaims.ClaimID
				and #AllClaims.ClaimStatus = #ArchiveAllClaims.ClaimStatus)


INSERT INTO  DataIOGeneric_232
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
Field4,
Field5,
Field6,
Field7,
Field8,
Field9,
Field10,
Field11,
Field12,
Field13
)
select distinct @intJobID,					-- mapJobID
 mapJobRunLogID,			-- mapJobRunLogID
 0,							-- mapDirectionFlag
 mapSystemID,				-- mapSystemID
 @intClientID,				-- mapClientID
 'D',						-- mapRecordType
 #AllClaims.ClaimID,
 #AllClaims.ClaimID,
 #AllClaims.ClaimID,
 #AllClaims.EmployeeID,
 #AllClaims.EmployerReferenceCode,
 REPLACE(CONVERT(varchar(10), #AllClaims.LastDateWorked, 121),'-','/'),
 REPLACE(CONVERT(varchar(10), #AllClaims.DateOfDisability, 121),'-','/'),
 REPLACE(CONVERT(varchar(10), #AllClaims.BenefitBeginDate, 121),'-','/'),
 REPLACE(CONVERT(varchar(10), #AllClaims.ApprovedThroughDate, 121),'-','/'),
 #AllClaims.LeaveReasonCode,
 #AllClaims.ClaimStatus,
 #AllClaims.StatusReason,
 REPLACE(CONVERT(varchar(10), #AllClaims.StatusReasonDate, 121),'-','/'),
 REPLACE(CONVERT(varchar(10), #AllClaims.DeliveryDate, 121),'-','/'),
 #AllClaims.ClaimID,
 #AllClaims.RecordType

from #AllClaims 
where mapActionCode = 'N'

select @varLogMsg = 'New Records inserted' + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

INSERT INTO  DataIOGeneric_232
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
Field4,
Field5,
Field6,
Field7,
Field8,
Field9,
Field10,
Field11,
Field12,
Field13
)
select distinct @intJobID,					-- mapJobID
 #AllClaims.mapJobRunLogID,			-- mapJobRunLogID
 0,							-- mapDirectionFlag
 #AllClaims.mapSystemID,				-- mapSystemID
 @intClientID,				-- mapClientID
 'D',						-- mapRecordType
 #AllClaims.ClaimID,
 #AllClaims.ClaimID,
 #AllClaims.ClaimID,
 #AllClaims.EmployeeID,
 #AllClaims.EmployerReferenceCode,
 case
	when isnull(#AllClaims.LastDateWorked,'99991231') != isnull(#ArchiveAllClaims.LastDateWorked,'99991231')
		then REPLACE(CONVERT(varchar(10), #AllClaims.LastDateWorked, 121),'-','/')
 end,
 case
	when isnull(#AllClaims.DateOfDisability,'99991231') != isnull(#ArchiveAllClaims.DateOfDisability,'99991231')
		then REPLACE(CONVERT(varchar(10), #AllClaims.DateOfDisability, 121),'-','/')
 end,
 case
	when isnull(#AllClaims.BenefitBeginDate,'99991231') != isnull(#ArchiveAllClaims.BenefitBeginDate,'99991231')
		then REPLACE(CONVERT(varchar(10), #AllClaims.BenefitBeginDate, 121),'-','/')
 end,
 case
	when isnull(#AllClaims.ApprovedThroughDate,'99991231') != isnull(#ArchiveAllClaims.ApprovedThroughDate,'99991231')
		then REPLACE(CONVERT(varchar(10), #AllClaims.ApprovedThroughDate, 121),'-','/')
 end,
 case 
	when isnull(#AllClaims.LeaveReasonCode,'') != isnull(#ArchiveAllClaims.LeaveReasonCode,'')
		then #AllClaims.LeaveReasonCode
 end,
 case 
	when isnull(#AllClaims.ClaimStatus,'') != isnull(#ArchiveAllClaims.ClaimStatus,'')
		then #AllClaims.ClaimStatus
 end,
 case 
	when isnull(#AllClaims.StatusReason,'') != isnull(#ArchiveAllClaims.StatusReason,'')
		then #AllClaims.StatusReason
 end,
 case
	when isnull(#AllClaims.StatusReasonDate,'99991231') != isnull(#ArchiveAllClaims.StatusReasonDate,'99991231')
		then REPLACE(CONVERT(varchar(10), #AllClaims.StatusReasonDate, 121),'-','/')
 end,
 case
	when isnull(#AllClaims.DeliveryDate,'99991231') != isnull(#ArchiveAllClaims.DeliveryDate,'99991231')
		then REPLACE(CONVERT(varchar(10), #AllClaims.DeliveryDate, 121),'-','/')
 end,
 #AllClaims.ClaimID,
 #AllClaims.RecordType

from #AllClaims 
	inner join #ArchiveAllClaims
		on #AllClaims.ClaimID = #ArchiveAllClaims.ClaimID
			and (#ArchiveAllClaims.ClaimStatus != 'Closed'	
				or (#ArchiveAllClaims.ClaimStatus = 'Closed' and #AllClaims.ClaimStatus != 'Closed'))
where #AllClaims.mapActionCode = 'c'

select @varLogMsg = 'Change Records inserted' + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'


EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

drop table #AllClaims
drop table #ArchiveAllClaims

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
