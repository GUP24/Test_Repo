/****** Object:  Stored Procedure dbo.sp_br_FormatPhoneField    Script Date: 2002-05-13 2:58:30 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_br_FormatPhoneField]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_br_FormatPhoneField]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_br_FormatPhoneField    Script Date: 2002-05-13 2:58:31 PM ******/
CREATE PROCEDURE [dbo].[sp_br_FormatPhoneField] (	@intEmployersId int,
													@intJobsId 		int,
													@varTableName 	varchar(255),
													@varFieldName 	varchar(255))

as

BEGIN

/*
** PRODUCTION DATE:
**
** CREATION DATE:		04/22/2002
** AUTHOR: 				Hung Bui
** PURPOSE: 			Format phone field as nnn-nnn-nnnn nnnn?
**
** MODIFICATION HISTORY:
**
*/

SET NOCOUNT ON

DECLARE @varSQL		varchar(2000)

-- Replace unwanted character like "(", ")" in phone field.
EXEC sp_br_ReplaceField	@intEmployersId, 
				@intJobsId, 
				@varTableName,
				@varFieldName,
				'(',
				''

EXEC sp_br_ReplaceField 	@intEmployersId, 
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
SET @varSQL = 	'UPDATE 	' + @varTableName + '
			SET		' + @varFieldName + ' = 
					CASE 
						WHEN LEN(' + @varFieldName + ') = 7 THEN 	
							LEFT(' + @varFieldName + ', 3) + ' + '''-''' + ' +
							RIGHT(' + @varFieldName + ', 4)' + '
						WHEN LEN(' + @varFieldName + ') = 10 THEN 	
							LEFT(' + @varFieldName + ', 3) + ' + '''-''' + ' +
							SUBSTRING(' + @varFieldName + ', 4, 3) + ' + '''-''' + ' +
							RIGHT(' + @varFieldName + ', 4)
						WHEN LEN(' + @varFieldName + ') > 10 THEN 	
							LEFT(' + @varFieldName + ', 3) + ' + '''-''' + ' +
							SUBSTRING(' + @varFieldName + ', 4, 3) + ' + '''-''' + ' +
							SUBSTRING(' + @varFieldName + ', 7, 4) + ' + '''-''' + ' +
							SUBSTRING(' + @varFieldName + ', 11, LEN(' + @varFieldName + ') - 10)
						ELSE ' + @varFieldName + '
					END
			WHERE	mapEmployersID = ' + CAST(@intEmployersId AS varchar) + '
			AND		mapJobsID = ' + CAST(@intJobsId AS varchar)
				
--PRINT (@varSQL)
EXEC(@varSQL)

END


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

