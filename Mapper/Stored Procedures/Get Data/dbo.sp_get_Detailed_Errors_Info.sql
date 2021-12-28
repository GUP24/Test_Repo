SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_Detailed_Errors_Info    Script Date: 4/5/2002 10:25:41 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_Detailed_Errors_Info]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_Detailed_Errors_Info]
GO

CREATE PROCEDURE [dbo].[sp_get_Detailed_Errors_Info]
	@iEmpID	int,
	@iJobID	int

AS

SET NOCOUNT ON

DECLARE @iErrorCode	int

DECLARE @vcTName	varchar(30)
DECLARE @vcCName	varchar(30)

DECLARE @vcSql	varchar(4000)

SET @vcSql = ''

DECLARE Errors_Cursor CURSOR FAST_FORWARD FOR

SELECT 	DISTINCT(mapErrorCodesID), TableName, ColumnName

FROM 		[eeMapper].[dbo].[mapErrors]

WHERE	mapJobsID = @iJobID

ORDER BY	mapErrorCodesID, TableName, ColumnName

OPEN Errors_Cursor

	FETCH NEXT FROM Errors_Cursor INTO @iErrorCode, @vcTName, @vcCName

		WHILE @@FETCH_STATUS = 0
			BEGIN
				SELECT @vcSql = 
					CASE @vcTName
						WHEN 'BAFFInEmployees' THEN 'SELECT b.ErrorName, b.ErrorDescription, c.RecordID, c.RecordType, c.SSN, a.TableName, a.ColumnName, c.'

						WHEN 'BAFFInEmployeeCoverage' THEN 'SELECT b.ErrorName, b.ErrorDescription, c.RecordID, c.RecordType, c.SSN, a.TableName, a.ColumnName, c.'

						WHEN 'BAFFInDependents' THEN 'SELECT b.ErrorName, b.ErrorDescription, c.RecordID, c.RecordType, c.SSN, a.TableName, a.ColumnName, c.'

						WHEN 'BAFFInDependentCoverage' THEN 'SELECT b.ErrorName, b.ErrorDescription, c.RecordID, c.RecordType, c.DependentsID, a.TableName, a.ColumnName, c.'

						WHEN 'BAFFInBeneficiaryPercentage' THEN 'SELECT b.ErrorName, b.ErrorDescription, c.RecordID, c.RecordType, c.DependentsID, a.TableName, a.ColumnName, c.'
					END

				SET @vcSql = @vcSql + @vcCName + char(13)
				SET @vcSql = @vcSql + 'FROM mapErrors a, mapErrorCodes b, ' + @vcTName + ' c' + char(13)
				SET @vcSql = @vcSql + 'WHERE a.mapJobsID = ' + CONVERT(varchar(10), @iJobID)  + char(13)
				SET @vcSql = @vcSql + 'AND a.mapErrorCodesID = ' + CONVERT(varchar(10), @iErrorCode) + char(13)
				SET @vcSql = @vcSql + 'AND a.TableName = ''' + @vcTName + '''' + char(13)
				SET @vcSql = @vcSql + 'AND a.ColumnName = ''' + @vcCName + '''' + char(13)
				SET @vcSql = @vcSql + 'AND a.RecordID = c.RecordID' + char(13)
				SET @vcSql = @vcSql + 'AND a.mapErrorCodesID = b.mapErrorCodesID' + char(13)
				SET @vcSql = @vcSql + 'ORDER BY a.mapErrorCodesID'

				-- PRINT @vcSql
				-- PRINT ''

				EXEC(@vcSql)				

				SET @vcSql = ''

				FETCH NEXT FROM Errors_Cursor INTO @iErrorCode, @vcTName, @vcCName
			END

CLOSE Errors_Cursor

DEALLOCATE Errors_Cursor


RETURN











GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

