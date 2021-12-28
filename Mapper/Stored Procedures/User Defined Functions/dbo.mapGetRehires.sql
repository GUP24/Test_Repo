/****** Object:  User Defined Function dbo.mapGetRehires    Script Date: 2003-07-18 4:18:17 PM ******/
if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[mapGetRehires]') and xtype in (N'FN', N'IF', N'TF'))
drop function [dbo].[mapGetRehires]
GO

SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

/****** Object:  User Defined Function dbo.mapGetRehires    Script Date: 2003-07-18 4:18:17 PM ******/

CREATE FUNCTION [dbo].[mapGetRehires] 
	(
	@intEmployersID int,
	@intJobsID 	int
	)

RETURNS TABLE 

AS
	RETURN 	SELECT  PC.[PersonsID]
		FROM	Persons50 AS PM
			INNER JOIN PersonsCampus AS PC
				ON ISNULL(PC.[PersonsID], 0) = ISNULL(PM.[CampusPersonsID], 0)
		WHERE	PM.[mapJobsID] = @intJobsID
		AND	PM.[eePersonStatusID] = 14
		AND	PC.[eePersonStatusID] = 1


GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

