SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_conversion_employerslocationname    Script Date: 4/5/2002 10:25:32 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_conversion_employerslocationname]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_conversion_employerslocationname]
GO

CREATE PROCEDURE [dbo].[sp_conversion_employerslocationname]
	@iEmpID	int,
	@iJobID	int,
	@vcTN		varchar(255),
	@vcFN		varchar(255),
	@iDirection	int		

/******************************************************************
Purpose :   	This Proc will process most of the information for PLIC C04 GE Capital Interface

Inputs  :  	EmployersID
		JobID
		TableName
		FieldName
		Direction	0==Inbound , 1==Outbound
		
Returns :   	None

Authors	:	Hung Bui	

History:		Hung Bui	11/19/2001	Created
*******************************************************************/

AS

SET NOCOUNT ON

DECLARE @vcSQL	varchar(4000)

IF @iDirection = 0
	BEGIN
		-- Convert EmployersLocationName
		SET @vcSQL = '
		UPDATE	e
		SET		' + @vcFN + ' = CAST(el.EmployersLocationID AS VARCHAR)
		FROM		' + @vcTN + ' AS e
					INNER JOIN camEmployers AS ce ON ce.EmployerKey = CAST(e.mapEmployersID AS VARCHAR)
					INNER JOIN camEmployersLocation AS el ON el.EmployersID = ce.EmployersID
						AND el.EmployerKey = e.' + @vcFN + '
		WHERE	e.mapEmployersID = ' + CAST(@iEmpID AS VARCHAR) + '
		AND		e.mapJobsID = ' + CAST(@iJobID AS VARCHAR)

		EXEC @vcSQL
	END
ELSE
	BEGIN
		-- Convert EmployersLocationName
		SET @vcSQL = '
		UPDATE	e
		SET		' + @vcFN + ' = CAST(el.EmployerKey AS VARCHAR)
		FROM		' + @vcTN + ' AS e
					INNER JOIN camEmployers AS ce ON ce.EmployerKey = CAST(e.mapEmployersID AS VARCHAR)
					INNER JOIN camEmployersLocation AS el ON el.EmployersID = ce.EmployersID
						AND CAST(el.EmployersLocationID AS VARCHAR)= e.' + @vcFN + '
		WHERE	e.mapEmployersID = ' + CAST(@iEmpID AS VARCHAR) + '
		AND		e.mapJobsID = ' + CAST(@iJobID AS VARCHAR)

		EXEC @vcSQL
	END

RETURN

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

