/****** Object:  Stored Procedure dbo.sp_Conversion_BAFF    Script Date: 2002-05-30 10:25:36 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Conversion_BAFF_EDL]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Conversion_BAFF_EDL]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_Conversion_BAFF    Script Date: 2002-05-30 10:25:36 AM ******/
create procedure [dbo].[sp_Conversion_BAFF_EDL]	
											(
											@intEmployersID 	AS int,
											@intJobsID 			AS int,
											@intLogLoadID		AS int
											)

AS

BEGIN

/*
** PRODUCTION DATE:
**
** CREATION DATE:			06/20/2003
** AUTHOR: 					Christopher Richards
** PURPOSE: 				To convert data from BAFF codes to Campus codes for the Colonial EDL File
**
** MODIFICATION HISTORY:	06/20/2003		CCR		CREATED
*/

set nocount on

DECLARE	@vcTableName	varchar(50)

DECLARE @dtFileDateTime smalldatetime


-- Get @dtFileDateTime from mapFileLoadLog table
SELECT	@dtFileDateTime = ISNULL(FileDateTime, GETDATE())
FROM	mapFileLoadLog
WHERE	mapFileLoadLogId = @intLogLoadID

-- ClassDate

-- *********************************
SET @vcTableName = 'BAFFInEmployeeCoverage'


-- Convert ProductsID
EXEC sp_conversion_ProductsID @intEmployersID, @intJobsID, @vcTableName, 'ProductsID'

-- Convert OptionsID
EXEC sp_conversion_OptionsID @intEmployersID, @intJobsID, @vcTableName, 'OptionsID'

-- Update PayPeriodCost field with '0' if it is null
EXEC sp_br_SetFieldValueToZero 	@intEmployersID, @intJobsID, @vcTableName, 'PayPeriodCost'

-- Update GoalAmount field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue 	@intEmployersID, @intJobsID, @vcTableName, 'GoalAmount', '0'

-- Update Volume field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue 	@intEmployersID, @intJobsID, @vcTableName, 'Volume', '0'

-- Update CoverageLevelsID field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue 	@intEmployersID, @intJobsID, @vcTableName, 'CoverageLevelsID', '0'

-- Update ProductStartDate field with CoverageBeginDate if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'ProductStartDate', 			'CoverageBeginDate'
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'CarrierStartDate', 			'CoverageBeginDate'
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'CoverageCostChangeDate', 	'CoverageChangeDate'

-- Update EstPCP1Patient field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'EstPCP1Patient', '0'

-- Update EstPCP2Patient field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'EstPCP2Patient', '0'

-- Update OptionComponent1 field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'OptionComponent1', '0'

-- Update OptionComponent2 field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'OptionComponent2', '0'

-- Update OptionComponent3 field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'OptionComponent3', '0'

-- Update OptionComponent4 field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'OptionComponent4', '0'

-- Update OptionComponent5 field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'OptionComponent5', '0'

-- Update OptionComponent6 field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'OptionComponent6', '0'

-- Update OptionComponent7 field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'OptionComponent7', '0'

-- Update OptionComponent8 field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'OptionComponent8', '0'

-- Update OptionComponent9 field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'OptionComponent9', '0'


EXEC sp_br_AssignmentDate				@intEmployersID, @intJobsID, @vcTableName, 'AssignmentDate'


-- Convert input code to appropriate code
EXEC sp_Conversion @intEmployersID, @intJobsID, @vcTableName

END

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

