CREATE procedure stage.sp_insert_mapJobsRunPrefs(	
					@intmapJobsID			int,
					@intmapJobsQueueID		int = 0,
					@imgUploadedFile		varbinary(max) = Null,
					@bitEditChecksOnly		bit,
					@intExistingNextYearMode	int = null,
					@intNextYearMode		int,
					@intExistingServerAddress	int = null,
					@intServerAddress		int,
					@intExistingTestMode		int = null,
					@intTestMode			int,
					@varExistingFtpPath		varchar(255) = null,
					@varFtpPath			varchar(255) = null,
					@varExistingFtpFilename		varchar(255) = null,
					@varFtpFilename			varchar(255) = null,
					@intLoadTerms			int = 0,
					@intExistingLoadTerms		int = 0,
					@varEmail			varchar(255) = null,
					@varAdditionalEmail		varchar(255) = null,
					@intmapJobsRunPrefsID		int Output
)

as

BEGIN

/*
** PRODUCTION DATE:
**
** CREATION DATE:		3/30/2004
** AUTHOR: 			Steven Cudd
** PURPOSE: 			Insert a record into the mapJobsRunPrefs table.
**
** MODIFICATION HISTORY
**
*/

declare @direction varchar(3),
	@UseUploadedFile int


-- Get Existing NextYearMode if it wasn't passed in.
if IsNull(@intExistingNextYearMode, '') = ''
	select 	@intExistingNextYearMode = NextYearMode
	from	mapJobsPrefs
	where	mapJobsID = @intmapJobsID


-- Get the Server Address
if IsNull(@intExistingServerAddress, '') = ''
begin
	select 	@direction = Direction
	from	mapJobs 
	where	mapJobsID = @intmapJobsID

	if @direction = 'IN'
		select 	@intExistingServerAddress = DestServerAddressID
		from 	mapJobs
		where	mapJobsID = @intmapJobsID
	else
		select 	@intExistingServerAddress = SourceServerAddressID
		from 	mapJobs
		where	mapJobsID = @intmapJobsID	
end


-- Get Existing TestMode if it wasn't passed in.
if IsNull(@intExistingTestMode, '') = ''
	select 	@intExistingTestMode = TestMode
	from	mapJobsPrefs
	where	mapJobsID = @intmapJobsID	


-- Set the @UseUploadedFile flag.
if @imgUploadedFile is not null
	set @UseUploadedFile = 1
else 
	set @UseUploadedFile = 0


-- Set the FTP Prefs (if there is no uploaded file).
if @UseUploadedFile = 0
begin
	if IsNull(@varExistingFtpPath, '') = ''
		select 	@varExistingFtpPath = Path
		from 	mapJobsFTP
		where	mapJobsID = @intmapJobsID	
		and	GetFileName is not null
	
	if IsNull(@varFtpPath, '') = ''
		select @varFtpPath = @varExistingFtpPath
	
	if IsNull(@varExistingFtpFilename, '') = ''
		select 	@varExistingFtpFilename = GetFileName
		from 	mapJobsFTP
		where	mapJobsID = @intmapJobsID	
		and	GetFileName is not null
	
	if IsNull(@varFtpFilename, '') = ''
		select @varFtpFilename = @varExistingFtpFilename
end

-- Look up the Existing LoadTerms
select 	@intExistingLoadTerms = IsNull(Value, 0)
from	mapJobsRegistry 
where 	KeyValue = 'AllowTermsToBeLoaded'
and 	mapJobsID = @intmapJobsID


-- Insert the record.
INSERT INTO	mapJobsRunPrefs	(
mapJobsID, 
mapJobsQueueID, 
UseUploadedFile, 
UploadedFile, 
EditChecksOnly, 
ExistingNextYearMode, 
NextYearMode, 
ExistingServerAddress, 
ServerAddress, 
ExistingTestMode, 
TestMode,
ExistingFtpPath,
FtpPath,
ExistingFtpFilename,
FtpFilename,
LoadTerms,
ExistingLoadTerms,
EmailAddress,
AdditionalEmailAddress
)
VALUES (
	@intmapJobsID, 
	@intmapJobsQueueID, 
	@UseUploadedFile, 
	@imgUploadedFile, 
	@bitEditChecksOnly, 
	@intExistingNextYearMode, 
	@intNextYearMode, 
	@intExistingServerAddress, 
	@intServerAddress, 
	@intExistingTestMode, 
	@intTestMode,
	@varExistingFtpPath,
	@varFtpPath,
	@varExistingFtpFilename,
	@varFtpFilename,
	@intLoadTerms,
	@intExistingLoadTerms,
	@varEmail,
	@varAdditionalEmail
)
	
Set @intmapJobsRunPrefsID = @@Identity

END

GO

dba.stagetodbo
