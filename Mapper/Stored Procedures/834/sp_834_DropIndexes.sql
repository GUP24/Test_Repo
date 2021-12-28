CREATE PROCEDURE [STAGE].sp_834_DropIndexes
					(
					@DropArchiveIndexes as int = 0
					)


AS


/******************************************************************
Purpose :   	This Proc will drop Indexes on DataOut834Tables

Inputs  :   	@DropArchiveIndexes.  If =1, drops indexes for Archive Tables.
		Default is 0 (DataOut834% tables).
		
Returns :   	None


History:	Nathan Johnson		04/02/2004 	Created

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

If IsNull(@DropArchiveIndexes, 0) NOT IN (0,1)
RETURN


If IsNull(@DropArchiveIndexes, 0) = 0
-- Drop Indexes for DataOut834% tables.
BEGIN
	if exists (select * from sysindexes where name = 'IX_DataOut834BGN_MapperID')
	DROP INDEX DataOut834BGN.IX_DataOut834BGN_MapperID
	 
	if exists (select * from sysindexes where name = 'IX_DataOut834DMG_MapperID')
	DROP INDEX DataOut834DMG.IX_DataOut834DMG_MapperID
	 
	if exists (select * from sysindexes where name = 'IX_DataOut834DTP_MapperID')
	DROP INDEX DataOut834DTP.IX_DataOut834DTP_MapperID
	 
	if exists (select * from sysindexes where name = 'IX_DataOut834HD_MapperID')
	DROP INDEX DataOut834HD.IX_DataOut834HD_MapperID
	 
	if exists (select * from sysindexes where name = 'IX_DataOut834INS_MapperID')
	DROP INDEX DataOut834INS.IX_DataOut834INS_MapperID
	 
	if exists (select * from sysindexes where name = 'IX_DataOut834LX_MapperID')
	DROP INDEX DataOut834LX.IX_DataOut834LX_MapperID
	 
	if exists (select * from sysindexes where name = 'IX_DataOut834N1_MapperID')
	DROP INDEX DataOut834N1.IX_DataOut834N1_MapperID
	 
	if exists (select * from sysindexes where name = 'IX_DataOut834N3_MapperID')
	DROP INDEX DataOut834N3.IX_DataOut834N3_MapperID
	 
	if exists (select * from sysindexes where name = 'IX_DataOut834N4_MapperID')
	DROP INDEX DataOut834N4.IX_DataOut834N4_MapperID
	 
	if exists (select * from sysindexes where name = 'IX_DataOut834NM1_MapperID')
	DROP INDEX DataOut834NM1.IX_DataOut834NM1_MapperID
	 
	if exists (select * from sysindexes where name = 'IX_DataOut834PER_MapperID')
	DROP INDEX DataOut834PER.IX_DataOut834PER_MapperID
	 
	if exists (select * from sysindexes where name = 'IX_DataOut834REF_MapperID')
	DROP INDEX DataOut834REF.IX_DataOut834REF_MapperID
END

ELSE
BEGIN 
-- Drop Indexes for ArchiveDataOut834% tables.
	If IsNull(@DropArchiveIndexes, 0) = 1
	BEGIN
		if exists (select * from sysindexes where name = 'IX_ArchiveDataOut834BGN_MapperID')
		DROP INDEX ArchiveDataOut834BGN.IX_ArchiveDataOut834BGN_MapperID
		 
		if exists (select * from sysindexes where name = 'IX_ArchiveDataOut834DMG_MapperID')
		DROP INDEX ArchiveDataOut834DMG.IX_ArchiveDataOut834DMG_MapperID
		 
		if exists (select * from sysindexes where name = 'IX_ArchiveDataOut834DTP_MapperID')
		DROP INDEX ArchiveDataOut834DTP.IX_ArchiveDataOut834DTP_MapperID
		 
		if exists (select * from sysindexes where name = 'IX_ArchiveDataOut834HD_MapperID')
		DROP INDEX ArchiveDataOut834HD.IX_ArchiveDataOut834HD_MapperID
		 
		if exists (select * from sysindexes where name = 'IX_ArchiveDataOut834INS_MapperID')
		DROP INDEX ArchiveDataOut834INS.IX_ArchiveDataOut834INS_MapperID
		 
		if exists (select * from sysindexes where name = 'IX_ArchiveDataOut834LX_MapperID')
		DROP INDEX ArchiveDataOut834LX.IX_ArchiveDataOut834LX_MapperID
		 
		if exists (select * from sysindexes where name = 'IX_ArchiveDataOut834N1_MapperID')
		DROP INDEX ArchiveDataOut834N1.IX_ArchiveDataOut834N1_MapperID
		 
		if exists (select * from sysindexes where name = 'IX_ArchiveDataOut834N3_MapperID')
		DROP INDEX ArchiveDataOut834N3.IX_ArchiveDataOut834N3_MapperID
		 
		if exists (select * from sysindexes where name = 'IX_ArchiveDataOut834N4_MapperID')
		DROP INDEX ArchiveDataOut834N4.IX_ArchiveDataOut834N4_MapperID
		 
		if exists (select * from sysindexes where name = 'IX_ArchiveDataOut834NM1_MapperID')
		DROP INDEX ArchiveDataOut834NM1.IX_ArchiveDataOut834NM1_MapperID
		 
		if exists (select * from sysindexes where name = 'IX_ArchiveDataOut834PER_MapperID')
		DROP INDEX ArchiveDataOut834PER.IX_ArchiveDataOut834PER_MapperID
		 
		if exists (select * from sysindexes where name = 'IX_ArchiveDataOut834REF_MapperID')
		DROP INDEX ArchiveDataOut834REF.IX_ArchiveDataOut834REF_MapperID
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
