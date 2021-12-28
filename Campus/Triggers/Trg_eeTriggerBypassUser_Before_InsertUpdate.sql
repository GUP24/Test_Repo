
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-- =============================================
-- Author:		<BViall>
-- Create date: <02/28/2008>
-- Description:	<Prevents PROD Campus UserID from being inserted>
-- =============================================
ALTER TRIGGER [Trg_eeTriggerBypassUser_Before_InsertUpdate] ON [dbo].[eeTriggerBypassUser] 
INSTEAD OF INSERT, UPDATE 
AS

/*-----------------------------------------------------------------------------------------------------------------------------------------
FOR:		Checking Coverage End Date
CAMPUS VERSION: 5.0
DATE CREATED:	[02/28/2008]
AUTHOR: 		[BViall]
DESCRIPTION:	[Prevents PROD Campus UserID from being inserted/updated]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________________________
date		name		description
--------------------------------------------------------------------------------------------------------------------------------------------*/

BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    IF NOT EXISTS (SELECT * FROM Inserted Where UserID LIKE '%C3B2A1PRD')
		BEGIN -- update record
			IF EXISTS (SELECT * FROM eeTriggerBypassUser e, Inserted i Where e.UserName = i.UserName)
				UPDATE	e
				SET		e.UserID	= i.UserID
				FROM	Inserted i, eeTriggerBypassUser e
				WHERE	e.UserName	= i.UserName
			ELSE IF EXISTS (SELECT * FROM eeTriggerBypassUser e, Inserted i Where e.UserID = i.UserID)
				UPDATE	e
				SET		e.UserName	= i.UserName
				FROM	Inserted i, eeTriggerBypassUser e
				WHERE	e.UserID	= i.UserID
			ELSE
				INSERT INTO eeTriggerBypassUser 
					(UserID, UserName)
				SELECT	UserID, UserName
				FROM	Inserted
		END
END
GO
