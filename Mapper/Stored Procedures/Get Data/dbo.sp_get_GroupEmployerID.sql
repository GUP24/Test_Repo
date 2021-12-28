SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_GroupEmployerID    Script Date: 4/5/2002 10:25:42 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_GroupEmployerID]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_GroupEmployerID]
GO

CREATE PROCEDURE [dbo].[sp_get_GroupEmployerID]
	@intEmployersID		int,
	@RetVal				int	OUTPUT

/******************************************************************
Purpose :   This stored procedure will return the GroupEmployerID  

Inputs  :	@intMapJobID	map job  id

Returns :   record set

Authors :	Thuy Bui	Created		10/07/2003
			Thuy Bui	Modified	02/27/2004
									Default GroupEmployerID = 5 for FBO
*******************************************************************/

AS

SET NOCOUNT ON
SET XACT_ABORT ON


IF @intEmployersID = 1000
	SET @RetVal = 5
ELSE
	BEGIN
		SELECT 	@RetVal = ISNULL(GroupEmployerID, 0)
		FROM 	camEmployers
		WHERE 	[EmployerKey] = CAST(@intEmployersID AS varchar)
	END

RETURN


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

