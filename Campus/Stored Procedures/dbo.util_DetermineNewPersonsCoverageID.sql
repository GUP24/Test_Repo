
if exists (select * from sysobjects where id = object_id(N'[dbo].[util_DetermineNewPersonsCoverageID]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[util_DetermineNewPersonsCoverageID]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE procedure dbo.util_DetermineNewPersonsCoverageID (
    @NewID int OUTPUT
)
WITH ENCRYPTION
as

/********************************************************************************
FOR:		util_DetermineNewPersonsCoverageID
CAMPUS VERSION: 4.5
DATE CREATED:	[Date]
AUTHOR: 	[Author Name]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
06/07/02	Subhash		Procedure Encrypted

********************************************************************************/

    declare @a int, @b int, @c int, @d int, @e int

    select @a = isnull( max(PersonsCoverageID), 0) from PersonCoverage
    select @b = isnull( max(PersonsCoverageID), 0) from AppPersonCoverage
    select @c = isnull( max(PersonsCoverageID), 0) from PendingPersCoverage
    select @d = isnull( max(PersonsCoverageID), 0) from NextYearPersonCoverage
    select @e = isnull( max(PersonsCoverageID), 0) from NextYearPendingPersCoverage

    select @NewID = 1 + (CASE WHEN @a > @b and @a > @c and @a > @d and @a > @e THEN @a
                              WHEN @b > @c and @b > @d and @b > @e THEN @b
                              WHEN @c > @d and @c > @e THEN @c
                              WHEN @d > @e THEN @d
                              ELSE @e
                         END )


return







GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[util_DetermineNewPersonsCoverageID]  TO [eeCampus]
GO



