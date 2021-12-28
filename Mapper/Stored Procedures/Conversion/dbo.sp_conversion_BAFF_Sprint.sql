/****** Object:  Stored Procedure dbo.sp_conversion_BAFF_Sprint    Script Date: 2002-05-30 10:25:36 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_conversion_BAFF_Sprint]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_conversion_BAFF_Sprint]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_conversion_BAFF_Sprint    Script Date: 2002-05-30 10:25:36 AM ******/
create procedure [dbo].[sp_conversion_BAFF_Sprint]	(@intEmployersID 	AS int,
											@intJobsID 			AS int,
											@intLogLoadID		AS int)

AS

BEGIN

/*
** PRODUCTION DATE:
**
** CREATION DATE:			06/18/2003
** AUTHOR: 					Hung Bui
** PURPOSE: 				To convert data from BAFF codes to Campus codes
**
** MODIFICATION HISTORY:	06/18/2003		HTB		CREATED
*/

set nocount on

DECLARE	@vcTableName	varchar(50)

DECLARE @dtFileDateTime smalldatetime


-- *********************************
SET @vcTableName = 'BAFFInEmployees'

-- Convert EmployersLocationName
EXEC sp_conversion_LocationName	@intEmployersID, @intJobsID, @vcTableName, 'EmployersLocationName'

-- Convert ClassID
EXEC sp_conversion_ClassID		@intEmployersID, @intJobsID, @vcTableName, 'ClassID'

-- Convert PayCycleID
EXEC sp_conversion_PayCycleID	@intEmployersID, @intJobsID, @vcTableName, 'PayCycleID'

-- MaritalStatusID
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'MaritalStatusID', '0'

EXEC sp_br_MaritalStatusID 		@intEmployersID, @intJobsID, @vcTableName, 'MaritalStatusID'

-- Update SalutationID field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'SalutationID', '0'

-- Adjusted Hire Date
EXEC sp_br_AdjustedHireDate		@intEmployersID, @intJobsID, @vcTableName, 'HireDate'

-- Get @dtFileDateTime from mapFileLoadLog table
SELECT	@dtFileDateTime = ISNULL(FileDateTime, GETDATE())
FROM	mapFileLoadLog
WHERE	mapFileLoadLogId = @intLogLoadID

-- ClassDate
EXEC sp_br_ClassDate 			@intEmployersID, @intJobsID, @vcTableName, 'ClassDate', @dtFileDateTime, '[HireDate]'

-- AddressChangeDate
EXEC sp_br_AddressChangeDate 	@intEmployersID, @intJobsID, @vcTableName, 'AddressChangeDate', @dtFileDateTime, '[HireDate]'

-- LocationChangeDate
EXEC sp_br_LocationChangeDate 	@intEmployersID, @intJobsID, @vcTableName, 'LocationChangeDate', 'HireDate'

-- Update HoursWorkedPerWeek field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'HoursWorkedPerWeek', '0'

-- Update PayCheckFreq field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'PayCheckFreq', '0'

-- HoursWorkedPerWeek
EXEC sp_br_HoursWorkedPerWeek	@intEmployersID, @intJobsID, @vcTableName, 'HoursWorkedPerWeek'

-- OrgFields
EXEC sp_conversion_OrgFieldsValues @intEmployersID, @intJobsID, @vcTableName, 1, 9

-- Update OverrideEligibilityFlag field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue 	@intEmployersID, @intJobsID, @vcTableName, 'OverrideEligibilityFlag', '0'


EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'ClassDate', 			101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'AddressChangeDate', 	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @vcTableName, 'LocationChangeDate',	101

EXEC sp_Conversion @intEmployersID, @intJobsID, @vcTableName


END

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

