CREATE PROCEDURE stage.sp_TC_834_IncludeEntireTransactionForChangedMembers
				(
				@intJobsID as int
				)


AS


/******************************************************************
Purpose :	This proc will ensure that the entire enrollment Transaction for 
		any "changed" member is sent in the 834 file.

		It accomplishes this in three steps:
		1.  Loops through all 834 DataOut tables and collects MapperIDs 
		    for any change.
		2.  If the change occurred for a dependent, makes sure that his/her
		    Subscriber is added to the list so that they will appear in the 
		    file as well.
		3.  Loops through all 834 DataOut tables and sets IncludeInFile = 1
		    for each MapperID in the list, where ErrorFlag is null and 
		    IncludeInFile was previously zero (0).

Inputs  :   	JobID
		
Returns :   	None

History:	Nathan Johnson		6/8/2004	Created

		Nathan Johnson		8/9/2004	Modified
		Changed to look for new records as well as changed ones (TD #742).

		Richard W Collins	12/7/2004	Modified
		Change file logic for INS03 and HD01 per TD #2386
		New records INS03 = '021'
		Changed records INS03 = '001'

		Nathan Johnson		01/20/2005	Modified
		Changed logic for setting HD01 to '001' or '024'.

		Nathan Johnson		02/10/2005	Modified
		Added exclusion for Loop 2310 (segments 53-56) so that if ONLY Loop 2310 changes,
		the person's record won't be sent. 
		NOTE 1: If the record is a new record, the Loop 2310 will be on the file anyway, which we want.
		NOTE 2: We also need to mark all segments in Loop 2310 with IncludeInFile != 1
			for any segments that are not being sent on new members (ActionFlag='N')
			so that the SE count will be correct.
		

Notes:		


*******************************************************************/

DECLARE	@intError	int
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)
DECLARE @sql varchar(4000)
DECLARE @varTableName varchar(255), @intSegmentID int

SET NOCOUNT ON

-- Create Temp table, to contain a list of MapperIDs that
-- we will want to send in the file.
create table #temp (MapperID varchar(36))


-- First go through all tables for Job and collect the MapperIDs 
-- for any record in any table that is marked as a Change.
DECLARE csr CURSOR FAST_FORWARD FOR  
SELECT T.TableName, S.mapSegmentID
FROM    mapJobsSegment JS   
  INNER JOIN mapSegment S  
   ON JS.mapSegmentID = S.mapSegmentID  
  INNER JOIN mapTables T  
   ON S.mapTablesID = T.mapTablesID  
WHERE   mapJobsID = @intJobsID  
AND  JS.ActiveSegment = 1  
AND  S.mapSegmentID NOT IN (62,64,1,2,3,4,5,6,7,8,61,65,63)  
  
open csr 

fetch next from csr into @varTableName, @intSegmentID
while @@fetch_status=0
begin
	set @sql = 'insert into #temp 
			select MapperID from ' + @varTableName + '
			where ActionFlag in (''C'', ''N'') 
			and mapSegmentID = ' + cast(@intSegmentID as varchar) + '
			and mapJobsID = ' + cast(@intJobsID as varchar) + '
			and IncludeInFile in (0,1) 
			and MapperID not in (select distinct t.MapperID from #temp t)'
	--print @sql
	exec(@sql)
	fetch next from csr into @varTableName, @intSegmentID
end

close csr
deallocate csr

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

-- Add to #temp table any Subscribers who have Dependents that have changed, but
-- the Subscriber did not change (we don't want to send a Dependent in a file 
-- without their Subscriber also in the file).
insert into #temp 
	select INS.SubscriberMapperID
	from DataOut834INS INS
	right outer join #temp t on t.MapperID = INS.MapperID
	where mapJobsID = @intJobsID
	and INS.IsSubscriber = 0
	and INS.SubscriberMapperID not in 
		(select MapperID from #temp)

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
	END



-- Second Cursor - Loop through each Table and change IncludeInFile to '1'
-- for each segment for this member, so the all of the segments that apply 
-- to each member will be sent in the file (only want where IncludeInFile is 
-- previously set to zero (0), because we don't want to send errored 
-- or blank records.
DECLARE csr CURSOR FAST_FORWARD FOR  
SELECT T.TableName, S.mapSegmentID
FROM    mapJobsSegment JS   
  INNER JOIN mapSegment S  
   ON JS.mapSegmentID = S.mapSegmentID  
  INNER JOIN mapTables T  
   ON S.mapTablesID = T.mapTablesID  
WHERE   mapJobsID = @intJobsID  
AND  JS.ActiveSegment = 1  
AND  S.mapSegmentID NOT IN (62,64,1,2,3,4,5,6,7,8,61,65,63)  
  
      
open csr 

fetch next from csr into @varTableName, @intSegmentID
while @@fetch_status=0
begin
	-- Set IncludeInFile=1 
	set @sql = 'update DO
			set IncludeInFile = 1
			from ' + @varTableName + ' DO
			inner join #temp t on DO.MapperID = t.MapperID
			where DO.mapSegmentID = ' + cast(@intSegmentID as varchar) + '
			and DO.IncludeInFile = 0 
			and DO.mapJobsID = ' + cast(@intJobsID as varchar) + '
			and DO.ErrorFlag is NULL'
	--print @sql
	exec(@sql)

	fetch next from csr into @varTableName, @intSegmentID
end

close csr
deallocate csr

drop table #temp

/*
	Richard W Collins	12/07/2004
	Change file logic for INS03 and HD01 per TD #2386
*/

UPDATE	DataOut834INS
SET	INS03_Maintenance_Type_Code = '021'
FROM	DataOut834INS
WHERE	ActionFlag = 'N'
AND	mapJobsID = @intJobsID

UPDATE	DataOut834INS
SET	INS03_Maintenance_Type_Code = '001'
FROM	DataOut834INS
WHERE	INS03_Maintenance_Type_Code Not In ('021','024')
AND	mapJobsID = @intJobsID


-- Change HD01 to '021' for new records, or '001' for change (if we 
-- haven't already set it to '024' for 'term'
UPDATE	HD
SET	HD01_Maintenance_Type_Code = CASE ActionFlag 	WHEN 'N' THEN '021'
							ELSE '001' END
FROM	DataOut834HD HD
WHERE	HD.HD01_Maintenance_Type_Code != '024'
AND	mapJobsID = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3
		GOTO ERRORHANDLER
	END


-- FOR CHANGE-ONLY FILES: Don't send Loop 2310 unless it's a new record.
UPDATE 	DataOut834LX
SET 	IncludeInFile = 99
WHERE 	mapJobsID = @intJobsID 
AND 	mapSegmentID = 52
AND 	IncludeInFile = 1
AND	IsNull(ActionFlag, '') != 'N'

UPDATE 	DataOut834NM1
SET 	IncludeInFile = 99
WHERE 	mapJobsID = @intJobsID 
AND 	mapSegmentID = 53
AND 	IncludeInFile = 1
AND	IsNull(ActionFlag, '') != 'N'

UPDATE 	DataOut834N4
SET 	IncludeInFile = 99
WHERE 	mapJobsID = @intJobsID 
AND 	mapSegmentID = 54
AND 	IncludeInFile = 1
AND	IsNull(ActionFlag, '') != 'N'

UPDATE 	DataOut834PER
SET 	IncludeInFile = 99
WHERE 	mapJobsID = @intJobsID 
AND 	mapSegmentID = 55
AND 	IncludeInFile = 1
AND	IsNull(ActionFlag, '') != 'N'

UPDATE 	DataOut834PLA
SET 	IncludeInFile = 99
WHERE 	mapJobsID = @intJobsID 
AND 	mapSegmentID = 56
AND 	IncludeInFile = 1
AND	IsNull(ActionFlag, '') != 'N'



IF @@ERROR != 0 
	BEGIN
		SET @intError = 4
		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'There was a problem finding the changed records.'
			WHEN 2 THEN 'There was a problem adding Subscribers to the MapperID list.'
			WHEN 3 THEN 'There was a problem marking the DataOut tables to send the whole transation for a changed member.'
			WHEN 4 THEN 'There was a problem removing Loop 2310 for previously-sent members.'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
