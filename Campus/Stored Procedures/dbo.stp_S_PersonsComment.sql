/*
IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[stp_S_PersonsComment]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_S_PersonsComment]
GO
*/
SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

-- EXEC dba.StageToDBO

CREATE PROCEDURE STAGE.stp_S_PersonsComment 
	@PersonsID int
AS


/**********************************************************************************************************************************************
--ProcedureName	: stp_S_PersonsComment
	-- Purpose	: For the Web Persons Comment page
	-- Notes	: Release 6.5
	-- Created By	: Carlis Knight
	-- Created On	: 1/29/2004

	-- Modifications:
	
	Date			Name			Description
	01/09/2009		Bobby Viall		TD7455 - Added rejection comments from RejectedAppPersonCoverage, RejectedPendingPersCoverage,
										RejectedAppDependentCoverage, & RejectedNYPendingPersCoverage tables
	03/12/2009		Bobby Viall		Corrected sorting - now sorts by DataChangeDate with timestamp, like it did before TD7455
**********************************************************************************************************************************************/

--Begin Test Code 
--Declare @PersonsID int
--Select @PersonsID = 1
--End Test Code

BEGIN
	SET NOCOUNT ON
	/*
	SELECT 	convert(varchar, pc.DataChangeDate,101) AS DateEntered, 
		FirstName + ' ' + LastName AS Admin, CommentType, Comment
	FROM	PersonsComment pc
		INNER JOIN Administration a ON pc.AuditLogonID = a.LogonID
		INNER JOIN eeCommentType ee ON pc.eeCommentTypeID = ee.eeCommentTypeID
	WHERE	PersonsID = @PersonsID
	ORDER BY pc.DataChangeDate DESC, PersonsCommentID DESC
	*/

	CREATE TABLE #tmpComments (ChangeDate smalldatetime, Admin varchar(100), CommentType varchar(50), Comment varchar(500), RecordID int identity(1,1))

--	PersonsComment
	INSERT INTO #tmpComments (ChangeDate, Admin, CommentType, Comment)
		SELECT 	pc.DataChangeDate, a.FirstName + ' ' + a.LastName, ee.CommentType, pc.Comment
		FROM	PersonsComment pc
		INNER JOIN Administration a 
			ON	pc.AuditLogonID		= a.LogonID
		INNER JOIN eeCommentType ee 
			ON	pc.eeCommentTypeID	= ee.eeCommentTypeID
		WHERE	pc.PersonsID		= @PersonsID
		ORDER BY pc.DataChangeDate, pc.PersonsCommentID

--	RejectedAppPersonCoverage
	INSERT INTO #tmpComments (ChangeDate, Admin, CommentType, Comment)
		SELECT 	pc.DataChangeDate, a.FirstName + ' ' + a.LastName, 'Rejected', 
			CASE	
				WHEN pc.RejectionReason IS NULL THEN pc.ReasonText
				ELSE pc.RejectionReason
			END
		FROM	RejectedAppPersonCoverage pc
		LEFT JOIN Administration a 
			ON	pc.AuditLogonID		= a.LogonID
		WHERE	pc.PersonsID		= @PersonsID
		ORDER BY pc.DataChangeDate, pc.AppPersonRecordID

--	RejectedPendingPersCoverage
	INSERT INTO #tmpComments (ChangeDate, Admin, CommentType, Comment)
		SELECT 	pc.DataChangeDate, a.FirstName + ' ' + a.LastName, 'Rejected', 
			CASE	
				WHEN pc.RejectionReason IS NULL THEN pc.ReasonText
				ELSE pc.RejectionReason
			END
		FROM	RejectedPendingPersCoverage pc
		LEFT JOIN Administration a 
			ON	pc.AuditLogonID		= a.LogonID
		WHERE	pc.PersonsID		= @PersonsID
		ORDER BY pc.DataChangeDate, pc.PendingPersRecordID

--	RejectedAppDependentCoverage
	INSERT INTO #tmpComments (ChangeDate, Admin, CommentType, Comment)
		SELECT 	pc.DataChangeDate, a.FirstName + ' ' + a.LastName, 'Rejected-Dep', 
			CASE	
				WHEN pc.RejectionReason IS NULL THEN pc.ReasonText
				ELSE pc.RejectionReason
			END
		FROM	RejectedAppDependentCoverage pc
		INNER JOIN Dependents d
			ON	pc.DependentsID		= d.DependentsID
		LEFT JOIN Administration a 
			ON	pc.AuditLogonID		= a.LogonID
		WHERE	d.PersonsID			= @PersonsID
		ORDER BY pc.DataChangeDate, pc.AppDepRecordID

--	RejectedNYPendingPersCoverage
	INSERT INTO #tmpComments (ChangeDate, Admin, CommentType, Comment)
		SELECT 	pc.DataChangeDate, a.FirstName + ' ' + a.LastName, 'Rejected-NY', 
			CASE	
				WHEN pc.RejectionReason IS NULL THEN pc.ReasonText
				ELSE pc.RejectionReason
			END
		FROM	RejectedNYPendingPersCoverage pc
		LEFT JOIN Administration a 
			ON	pc.AuditLogonID		= a.LogonID
		WHERE	pc.PersonsID		= @PersonsID
		ORDER BY pc.DataChangeDate, pc.PersonsCoverageID

	SELECT	CONVERT(varchar,ChangeDate,101) AS DateEntered, Admin, CommentType, Comment 
	FROM	#tmpComments 
	ORDER BY ChangeDate DESC, RecordID DESC

	DROP TABLE #tmpComments
END

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO