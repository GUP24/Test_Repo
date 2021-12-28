/******************************************************************

History : Jay Buckley 03-31-2015 added use of JobsRegistryKey BA_SkipExcelFiles
		
Notes :

*******************************************************************/

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_mapFileLoadLocations    Script Date: 4/5/2002 10:25:41 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_mapFileLoadLocations]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_mapFileLoadLocations]
GO

Create Procedure [stage].[sp_get_mapFileLoadLocations]
	@iEmpID	int,
	@iJobID	int

AS

SET NOCOUNT ON

Declare @SkipExcel as char
if exists (Select * from mapJobsRegistry
		Where mapJobsID = @iJobID
			and KeyValue = 'BA_SkipExcelFiles'
			and Value = 1)
			set @SkipExcel = 'Y'
		else
			set @SkipExcel = 'N'
			
if @SkipExcel = 'N'
Begin
--- Orignal select before additon of JobsRegistryKey
	SELECT	
		(SELECT	DISTINCT mt.TableName
			FROM		mapFieldFormats AS mff 
			INNER JOIN mapTables AS mt ON mt.mapTablesID = mff.mapTablesID
			WHERE 	mff.mapFileFormatsID = mfll.mapFileFormatsID) AS 'TableName',
			mfll.*
		FROM		mapFileLoadLocations AS mfll
		WHERE	mfll.mapJobsID = @iJobID
--- end Orignal code
End	
else
Begin
	SELECT	
		(SELECT	DISTINCT mt.TableName
			FROM		mapFieldFormats AS mff 
			INNER JOIN mapTables AS mt ON mt.mapTablesID = mff.mapTablesID
			WHERE 	mff.mapFileFormatsID = mfll.mapFileFormatsID) AS 'TableName',
			mfll.*
		FROM		mapFileLoadLocations AS mfll
		WHERE	mapJobsID = @iJobID
			and mapFileTypesID <> 105
End

RETURN


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


Exec dba.stagetodbo
Go