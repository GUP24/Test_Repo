CREATE PROCEDURE stage.Stp_P_Mapper_PostNightlyProcess
	(
		@intUseCOP				int = 1
	)
AS

/********************************************************************************
FOR:		MAPPER - Mark MapperBackup, Backup Campus (if useCOP is set to 1) 
CAMPUS VERSION: 7.52010
DATE CREATED:	[5/21/2007]
AUTHOR: 	[Richard Collins]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
7/14/2008	Carlis		Changed the DBA section to reflect new servers.
________________________________________________________________________________

********************************************************************************/
-- Mark Campus with Date/Time prior to Starting Backup

UPDATE	MS
SET		SettingValue = Getdate()
FROM	MapperSettings MS
WHERE	MS.[SettingName] = 'MapperBackup'

-- If we are using COP as Outbound Source for Mapper Jobs then Start Backup
IF(@intUseCOP = 1)
BEGIN

	/**************************************************************  
	DBA - PLEASE MODIFY THIS SECTION AS NEEDED TO MAINTAIN BACKUP  
	***************************************************************/  
	declare @append nvarchar(1024)
	declare @fn0 nvarchar(1024)
	declare @rc int

	--Campus - 
	set @append = '_' + left(replace(replace(replace(convert(nvarchar, getdate(), 120), '-', ''), ':', ''), ' ', ''), 12)
	set @fn0 = N'P:\Backups\TierA\Campus_MSSQL' + @append + N'.BAK'
	exec @rc = master.dbo.xp_backup_database @database = N'Campus', @GUID = N'92479877-5679-44FE-B60E-6E4AD2229EED', @filename = @fn0, @backupname = N'Campus RO Backup', @desc = N'Backup of Campus for Rollover', @init = 1, @with = N'SKIP', @with = N'STATS = 10'
	 
	--Campus_Inc - 
	set @append = '_' + left(replace(replace(replace(convert(nvarchar, getdate(), 120), '-', ''), ':', ''), ' ', ''), 12)
	set @fn0 = N'P:\Backups\TierA\Campus_Inc_MSSQL' + @append + N'.BAK'
	exec @rc = master.dbo.xp_backup_database @database = N'Campus_Inc', @GUID = N'C2457C06-443C-400F-947D-B431CEA51D0D', @filename = @fn0, @backupname = N'Campus_Inc backup', @desc = N'Backup of Campus_Inc for Rollover', @init = 1, @with = N'SKIP', @with = N'STATS = 10'
	/**************************************************************  
	End DBA Section  
	***************************************************************/  
	  
END




