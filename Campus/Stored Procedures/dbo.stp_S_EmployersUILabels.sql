IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[stp_S_EmployersUILabels]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_S_EmployersUILabels]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_S_EmployersUILabels
			@employersID int
AS


/**********************************************************************************************************************************************
--ProcedureName	: stp_S_EmployersUILabels
	-- Purpose	: Select all labels (default and employer specific) that will be used by a client
	-- Notes	: Spec 60-02
	-- Created By	: Carlis Knight
	-- Created On	: 10/8/2004

	-- Modifications:
	
Date			Name			Description

**********************************************************************************************************************************************/

-- Begin Test Code 
-- Declare @EmployersID int
-- Set @EmployersID = 1
-- End Test Code


--Begin Variable Declaration
Declare @tmpLabel Table(
	eeUILabelID int,
	labelText varchar(50))
--End Variable Declaration


-- Begin Variable Initialization
-- End Variable Initialization
BEGIN
	SET NOCOUNT ON

	INSERT INTO @tmpLabel
	SELECT 	eeUILabelID, LabelDefaultText
	FROM	eeUILabel

	UPDATE	t
	SET	labelText = e.LabelText
	FROM	@tmpLabel t INNER JOIN EmployersUILabel e on t.eeUILabelID = e.eeUILabelID
	WHERE	e.EmployersID = @EmployersID

	SELECT * FROM @tmpLabel

END

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
