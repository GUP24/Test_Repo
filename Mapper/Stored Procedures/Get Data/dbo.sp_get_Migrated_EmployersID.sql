SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_Migrated_EmployersID    Script Date: 4/5/2002 10:25:42 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_Migrated_EmployersID]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_Migrated_EmployersID]
GO

CREATE PROCEDURE [dbo].[sp_get_Migrated_EmployersID]
	@intmapEmployersID	int,
	@intmapJobID		int,
	@intNewEmpID		int	OUTPUT

AS

SET NOCOUNT ON
SET XACT_ABORT ON

SELECT	@intNewEmpID = EmployersID
FROM		camEmployers
WHERE	EmployerKey =  @intmapEmployersID

-- PRINT CONVERT(varchar(10), @intNewEmpID)  

RETURN





GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

