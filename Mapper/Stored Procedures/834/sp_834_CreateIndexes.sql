CREATE PROCEDURE [STAGE].sp_834_CreateIndexes
					(
					@CreateArchiveIndexes as int = 0
					)


AS


/******************************************************************
Purpose :   	This Proc will create Indexes on DataOut834Tables

Inputs  :   	@CreateArchiveIndexes.  If =1, dreates indexes for Archive Tables.
		Default is 0 (DataOut834% tables).
		
Returns :   	None


History:	Nathan Johnson		06/25/2004 	Created

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

If IsNull(@CreateArchiveIndexes, 0) NOT IN (0,1)
RETURN


If IsNull(@CreateArchiveIndexes, 0) = 0
-- Create Indexes for DataOut834% tables.
BEGIN
	CREATE  INDEX [IX_DataOut834DMG_MapperID] ON [dbo].[DataOut834DMG]([MapperID], [PersonsMapperID], [SubscriberMapperID], [DependentsMapperID], [mapFileLoadLogID], [mapJobsID], [mapEmployersID]) WITH  FILLFACTOR = 90 ON [PRIMARY]
	CREATE  INDEX [IX_DataOut834DTP_MapperID] ON [dbo].[DataOut834DTP]([MapperID], [PersonsMapperID], [SubscriberMapperID], [DependentsMapperID], [mapFileLoadLogID], [mapJobsID], [mapEmployersID]) WITH  FILLFACTOR = 90 ON [PRIMARY]
	CREATE  INDEX [IX_DataOut834HD_MapperID] ON [dbo].[DataOut834HD]([MapperID], [PersonsMapperID], [SubscriberMapperID], [DependentsMapperID], [mapFileLoadLogID], [mapJobsID], [mapEmployersID]) WITH  FILLFACTOR = 90 ON [PRIMARY]
	CREATE  INDEX [IX_DataOut834INS_MapperID] ON [dbo].[DataOut834INS]([MapperID], [PersonsMapperID], [SubscriberMapperID], [DependentsMapperID], [mapFileLoadLogID], [mapJobsID], [mapEmployersID]) WITH  FILLFACTOR = 90 ON [PRIMARY]
	CREATE  INDEX [IX_DataOut834LX_MapperID] ON [dbo].[DataOut834LX]([MapperID], [PersonsMapperID], [SubscriberMapperID], [DependentsMapperID], [mapFileLoadLogID], [mapJobsID], [mapEmployersID]) WITH  FILLFACTOR = 90 ON [PRIMARY]
	CREATE  INDEX [IX_DataOut834N1_MapperID] ON [dbo].[DataOut834N1]([MapperID], [PersonsMapperID], [SubscriberMapperID], [DependentsMapperID], [mapFileLoadLogID], [mapJobsID], [mapEmployersID]) WITH  FILLFACTOR = 90 ON [PRIMARY]
	CREATE  INDEX [IX_DataOut834N3_MapperID] ON [dbo].[DataOut834N3]([MapperID], [PersonsMapperID], [SubscriberMapperID], [DependentsMapperID], [mapFileLoadLogID], [mapJobsID], [mapEmployersID]) WITH  FILLFACTOR = 90 ON [PRIMARY]
	CREATE  INDEX [IX_DataOut834N4_MapperID] ON [dbo].[DataOut834N4]([MapperID], [PersonsMapperID], [SubscriberMapperID], [DependentsMapperID], [mapFileLoadLogID], [mapJobsID], [mapEmployersID]) WITH  FILLFACTOR = 90 ON [PRIMARY]
	CREATE  INDEX [IX_DataOut834NM1_MapperID] ON [dbo].[DataOut834NM1]([MapperID], [PersonsMapperID], [SubscriberMapperID], [DependentsMapperID], [mapFileLoadLogID], [mapJobsID], [mapEmployersID]) WITH  FILLFACTOR = 90 ON [PRIMARY]
	CREATE  INDEX [IX_DataOut834PER_MapperID] ON [dbo].[DataOut834PER]([MapperID], [PersonsMapperID], [SubscriberMapperID], [DependentsMapperID], [mapFileLoadLogID], [mapJobsID], [mapEmployersID]) WITH  FILLFACTOR = 90 ON [PRIMARY]
	CREATE  INDEX [IX_DataOut834REF_MapperID] ON [dbo].[DataOut834REF]([MapperID], [PersonsMapperID], [SubscriberMapperID], [DependentsMapperID], [mapFileLoadLogID], [mapJobsID], [mapEmployersID]) WITH  FILLFACTOR = 90 ON [PRIMARY]
END

ELSE
BEGIN 
-- Create Indexes for ArchiveDataOut834% tables.
	If IsNull(@CreateArchiveIndexes, 0) = 1
	BEGIN
		CREATE  INDEX [IX_ArchiveDataOut834DMG_MapperID] ON [dbo].[ArchiveDataOut834DMG]([MapperID], [PersonsMapperID], [SubscriberMapperID], [DependentsMapperID], [mapFileLoadLogID], [mapJobsID], [mapEmployersID]) WITH  FILLFACTOR = 90 ON [PRIMARY]
		CREATE  INDEX [IX_ArchiveDataOut834DTP_MapperID] ON [dbo].[ArchiveDataOut834DTP]([MapperID], [PersonsMapperID], [SubscriberMapperID], [DependentsMapperID], [mapFileLoadLogID], [mapJobsID], [mapEmployersID]) WITH  FILLFACTOR = 90 ON [PRIMARY]
		CREATE  INDEX [IX_ArchiveDataOut834HD_MapperID] ON [dbo].[ArchiveDataOut834HD]([MapperID], [PersonsMapperID], [SubscriberMapperID], [DependentsMapperID], [mapFileLoadLogID], [mapJobsID], [mapEmployersID]) WITH  FILLFACTOR = 90 ON [PRIMARY]
		CREATE  INDEX [IX_ArchiveDataOut834INS_MapperID] ON [dbo].[ArchiveDataOut834INS]([MapperID], [PersonsMapperID], [SubscriberMapperID], [DependentsMapperID], [mapFileLoadLogID], [mapJobsID], [mapEmployersID]) WITH  FILLFACTOR = 90 ON [PRIMARY]
		CREATE  INDEX [IX_ArchiveDataOut834LX_MapperID] ON [dbo].[ArchiveDataOut834LX]([MapperID], [PersonsMapperID], [SubscriberMapperID], [DependentsMapperID], [mapFileLoadLogID], [mapJobsID], [mapEmployersID]) WITH  FILLFACTOR = 90 ON [PRIMARY]
		CREATE  INDEX [IX_ArchiveDataOut834N1_MapperID] ON [dbo].[ArchiveDataOut834N1]([MapperID], [PersonsMapperID], [SubscriberMapperID], [DependentsMapperID], [mapFileLoadLogID], [mapJobsID], [mapEmployersID]) WITH  FILLFACTOR = 90 ON [PRIMARY]
		CREATE  INDEX [IX_ArchiveDataOut834N3_MapperID] ON [dbo].[ArchiveDataOut834N3]([MapperID], [PersonsMapperID], [SubscriberMapperID], [DependentsMapperID], [mapFileLoadLogID], [mapJobsID], [mapEmployersID]) WITH  FILLFACTOR = 90 ON [PRIMARY]
		CREATE  INDEX [IX_ArchiveDataOut834N4_MapperID] ON [dbo].[ArchiveDataOut834N4]([MapperID], [PersonsMapperID], [SubscriberMapperID], [DependentsMapperID], [mapFileLoadLogID], [mapJobsID], [mapEmployersID]) WITH  FILLFACTOR = 90 ON [PRIMARY]
		CREATE  INDEX [IX_ArchiveDataOut834NM1_MapperID] ON [dbo].[ArchiveDataOut834NM1]([MapperID], [PersonsMapperID], [SubscriberMapperID], [DependentsMapperID], [mapFileLoadLogID], [mapJobsID], [mapEmployersID]) WITH  FILLFACTOR = 90 ON [PRIMARY]
		CREATE  INDEX [IX_ArchiveDataOut834PER_MapperID] ON [dbo].[ArchiveDataOut834PER]([MapperID], [PersonsMapperID], [SubscriberMapperID], [DependentsMapperID], [mapFileLoadLogID], [mapJobsID], [mapEmployersID]) WITH  FILLFACTOR = 90 ON [PRIMARY]
		CREATE  INDEX [IX_ArchiveDataOut834REF_MapperID] ON [dbo].[ArchiveDataOut834REF]([MapperID], [PersonsMapperID], [SubscriberMapperID], [DependentsMapperID], [mapFileLoadLogID], [mapJobsID], [mapEmployersID]) WITH  FILLFACTOR = 90 ON [PRIMARY]
	END
END



IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Dropping 834 Table Indexes.'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
