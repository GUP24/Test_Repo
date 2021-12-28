  
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_br_FormatPhoneField_Paren]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_br_FormatPhoneField_Paren]
GO

CREATE PROCEDURE [dbo].[sp_br_FormatPhoneField_Paren] (	
								@intEmployersId int,
								@intJobsId 		int,
								@varTableName 	varchar(255),
								@varFieldName 	varchar(255)
								)

as

BEGIN

/*
** PRODUCTION DATE:
**
** CREATION DATE:		08/30/2004
** AUTHOR: 				Thuy Bui
** PURPOSE: 			Format phone field as (nnn)nnn-nnnn
**
** MODIFICATION HISTORY:
**
*/

SET NOCOUNT ON

DECLARE @varSQL		varchar(2000)

/*
DECLARE	@intEmployersId int,
		@intJobsId 		int,
		@varTableName 	varchar(255),
		@varFieldName 	varchar(255)

SELECT	@intEmployersId = xxx,
		@intJobsId 		= xxx,
		@varTableName 	= 'xxx',
		@varFieldName 	= 'xxx'
*/

-- Replace unwanted character like "(", ")" in phone field.
EXEC sp_br_ReplaceField	@intEmployersId, 
						@intJobsId, 
						@varTableName,
						@varFieldName,
						'(',
						''

EXEC sp_br_ReplaceField @intEmployersId, 
						@intJobsId, 
						@varTableName,
						@varFieldName,
						')',
						''

EXEC sp_br_ReplaceField	@intEmployersId, 
						@intJobsId, 
						@varTableName,
						@varFieldName,
						'-',
						''

-- Get rid of blanks
EXEC sp_br_ReplaceField	@intEmployersId, 
						@intJobsId, 
						@varTableName,
						@varFieldName,
						' ',
						''

-- Format phone field as nnn-nnn-nnn nnnn
SET @varSQL = 	'
	UPDATE 	' + @varTableName + '
	SET		' + @varFieldName + ' = 
		CASE 
			WHEN LEN(' + @varFieldName + ') = 7 THEN 	
				LEFT(' + @varFieldName + ', 3) + ''-'' +
				RIGHT(' + @varFieldName + ', 4)' + '
			WHEN LEN(' + @varFieldName + ') = 10 THEN 	
				''('' + LEFT(' + @varFieldName + ', 3) + '')'' +
				SUBSTRING(' + @varFieldName + ', 4, 3) + ''-'' +
				RIGHT(' + @varFieldName + ', 4)
			WHEN LEN(' + @varFieldName + ') > 10 THEN 	
				''('' + LEFT(' + @varFieldName + ', 3) + '')'' +
				SUBSTRING(' + @varFieldName + ', 4, 3) + ''-'' +
				SUBSTRING(' + @varFieldName + ', 7, 4) + ''-'' +
				SUBSTRING(' + @varFieldName + ', 11, LEN(' + @varFieldName + ') - 10)
			ELSE ' + @varFieldName + '
		END
	WHERE	mapJobsID = ' + CAST(@intJobsId AS varchar)
				
--PRINT (@varSQL)
EXEC(@varSQL)

END



GO
