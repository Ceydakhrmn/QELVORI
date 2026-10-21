package com.qelvori.folder.service;

import com.qelvori.common.exception.DuplicateNameException;
import com.qelvori.folder.dto.FolderRequest;
import com.qelvori.folder.dto.FolderResponse;
import com.qelvori.folder.entity.Folder;
import com.qelvori.folder.exception.FolderNotFoundException;
import com.qelvori.folder.repository.FolderRepository;
import java.util.List;
import java.util.UUID;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@Transactional(readOnly = true)
public class FolderService {

    private final FolderRepository folderRepository;

    public FolderService(FolderRepository folderRepository) {
        this.folderRepository = folderRepository;
    }

    public List<FolderResponse> list(UUID userId) {
        return folderRepository.findAllByUserIdOrderByNameAsc(userId).stream().map(FolderResponse::from).toList();
    }

    @Transactional
    public FolderResponse create(UUID userId, FolderRequest request) {
        String name = request.name().strip();
        requireUniqueName(userId, name, null);
        return FolderResponse.from(folderRepository.saveAndFlush(new Folder(userId, name, request.color())));
    }

    @Transactional
    public FolderResponse update(UUID userId, UUID id, FolderRequest request) {
        Folder folder = findFolder(userId, id);
        String name = request.name().strip();
        requireUniqueName(userId, name, id);
        folder.update(name, request.color());
        return FolderResponse.from(folderRepository.saveAndFlush(folder));
    }

    /** Notes in the folder are kept; the database moves them out of the folder. */
    @Transactional
    public void delete(UUID userId, UUID id) {
        folderRepository.delete(findFolder(userId, id));
    }

    /** Used by notes to make sure a folder belongs to the user before assigning it. */
    public void requireOwned(UUID userId, UUID id) {
        findFolder(userId, id);
    }

    private Folder findFolder(UUID userId, UUID id) {
        return folderRepository.findByIdAndUserId(id, userId).orElseThrow(() -> new FolderNotFoundException(id));
    }

    private void requireUniqueName(UUID userId, String name, UUID excludeId) {
        if (folderRepository.existsByName(userId, name, excludeId)) {
            throw new DuplicateNameException("A folder with this name already exists.");
        }
    }
}
