SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_employer_FEID    Script Date: 4/5/2002 10:25:41 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_employer_FEID]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_employer_FEID]
GO

CREATE PROCEDURE [dbo].[sp_get_employer_FEID]
	@iEmpID	int

AS

SET NOCOUNT ON

DECLARE @FEDID	int

SELECT 	FEDID

FROM		camEmployers

WHERE	EmployerKey = @iEmpID

RETURN 





GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

